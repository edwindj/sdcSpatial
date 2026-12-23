#' Create a raster map with privacy awareness, based on terra
#'
#' `sdc_rast` creates a raster map with several layers ("sum", "count", "mean")
#' from point data `x`, and keeps the information needed to calculate the
#' sensitivity to privacy disclosure for each raster cell. It is the successor of
#' [sdc_raster()] and builds on [terra::SpatRaster-class] objects.
#'
#' Different from a `sdc_raster`, a `sdc_rast` object also contains the original
#' points and values, which are needed to calculate the disclosure risk
#' after protection.
#'
#' @section Microdata:
#' A `sdc_rast` object contains the original records (`$data`), also when it has
#' been protected. Do not share or publish the object itself, but the result of [release_rast()].
#'
#' @section Saving:
#' A `sdc_rast` contains a pointer to memory, so [saveRDS()] and [save()] do not
#' work directly: use [wrap()][wrap,sdc_rast-method] first.
#'
#' @param x point data: [terra::SpatVector-class], `sf`,
#' `SpatialPointsDataFrame`, or a `data.frame` or `matrix` with coordinates.
#' The coordinates of a `data.frame` or `matrix` are its columns `x` and `y`, or
#' the first two columns if these do not exist.
#' @param variable name of a data column, or a `numeric` or `logical` with a value
#' for each point in `x`. Negative values are not allowed.
#' @param r either the desired resolution or an existing [terra::SpatRaster-class]
#' (or `raster::raster()`) object. In the first case the crs of `x` (if present) is
#' used, in the latter the extent, resolution and crs of `r`.
#' @param max_risk `numeric`, a cell with a higher [disclosure_risk()] is
#' considered sensitive.
#' @param min_count `numeric`, a cell with less than `min_count`
#' observations is considered sensitive.
#' @param risk_type "external", "internal" or "discrete", see [disclosure_risk()].
#' A `logical` variable always has the risk type "discrete".
#' @param ... not used at the moment
#' @param field synonym for `variable`. If both are supplied, `field` has precedence.
#' @return object of `class` "sdc_rast":
#' - `$value`: [terra::SpatRaster-class] with layers `sum`, `count`, `mean`, `scale`
#' and for a numeric variable also `max` and `max2`, the two largest contributions.
#' [protect_smooth()] and [protect_wavelet()] add `contributors`, [protect_quadtree()] adds `zoom`.
#' - `$data`: [data.table::data.table()] with the columns `x`, `y`, `value` and `cell`, the
#' cell number in `$value`. Points with missing data or outside of the raster are left out.
#' - `$max_risk`, `$min_count`, `$risk_type`: see above.
#' - `$type`: data type of `variable`, either "numeric" or "logical".
#' @example ./example/sdc_rast.R
#' @export
#' @family sensitive
sdc_rast <- function(
  x,
  variable,
  r = 200,
  max_risk = 0.95,
  min_count = 10,
  risk_type = c("external", "internal", "discrete"),
  ...,
  field = variable
){
  risk_type <- match.arg(risk_type)
  p <- read_points(x, field = field)

  if (is.numeric(r)){
    r <- create_rast(p$data, res = r, crs = p$crs)
  } else if (is(r, "SpatRaster") || is(r, "Raster")){
    # only the geometry is used
    r <- terra::rast(terra::rast(r), nlyrs = 1)
    if (nzchar(p$crs) && nzchar(terra::crs(r)) && !terra::same.crs(p$crs, r)){
      warning("'x' and 'r' have a different crs.", call. = FALSE)
    }
  } else {
    stop("'r' must be either a raster or the size of a raster", call. = FALSE)
  }

  data <- p$data
  data$cell <- terra::cellFromXY(r, as.matrix(data[, c("x", "y")]))
  outside <- is.na(data$cell)
  if (all(outside)){
    stop("none of the points is within the extent of 'r'.", call. = FALSE)
  }
  if (any(outside)){
    message(sum(outside), " point(s) outside of the raster were removed.")
    data <- data[!outside, ]
  }
  data.table::setkeyv(data, "cell")

  type <- if (is.logical(data$value)) "logical" else "numeric"

  new_sdc_rast(
    rasterize_points(data, r),
    data = data,
    type = type,
    max_risk = max_risk,
    min_count = min_count,
    risk_type = if (type == "logical") "discrete" else risk_type
  )
}

new_sdc_rast <- function(
  value,
  data,
  type = c("numeric", "logical"),
  max_risk,
  min_count,
  risk_type,
  support = "cell"
){
  structure(
    list(
      value = value,
      data = data,
      max_risk = max_risk,
      min_count = min_count,
      risk_type = risk_type,
      type = match.arg(type),
      # over which cells a record is spread:
      # - cell: only its own cell
      # - block: evenly over a quadtree block
      # - kernel: otherwise. After a next step `max` and `max2` are upper bounds, and
      #   `contributors` a lower bound
      # - wavelet: with positive and negative weights, no next step possible
      support = support
    ), class = "sdc_rast")
}

is_sdc_rast <- function(x, ...){
  inherits(x, "sdc_rast")
}

assert_sdc_rast <- function(x, ...){
  if (!is_sdc_rast(x)){
    stop("an object of type sdc_rast was expected.", call. = FALSE)
  }
}

#' @export
print.sdc_rast <- function(x, ...){
  cat(
    x$type,
    "sdc_rast object: \n",
    "  resolution:",
    terra::res(x$value),
    ",  max_risk:",
    x$max_risk,
    ", min_count:",
    x$min_count,
    "\n   mean sensitivity score [0,1]: ",
    sensitivity_score(x),
    "\n   contains",
    nrow(x$data),
    "original records (microdata): do not share this object, see release_rast().\n"
  )
  invisible(x)
}
