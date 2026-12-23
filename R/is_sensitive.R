#' Return raster with sensitive locations.
#'
#' Create a binary raster with sensitive locations.
#'
#' By default the risk settings are taken from `x`, but they can be overriden.
#'
#' Different risk functions can be used:
#'
#' - external (numeric variable), calculates how much the largest value comprises the total sum
#' - internal (numeric variable), calculates how much the largest value comprises the sum without the second largest value
#' - discrete (logical variable), calculates the fraction of sensitive values.
#'
#' @param x [sdc_rast()] or [sdc_raster()] object.
#' @param max_risk a risk value higher than `max_risk` will be sensitive.
#' @param min_count a count lower than `min_count` will be sensitive. For a smoothed `sdc_rast` this is
#' the number of records that contribute to a cell, see [protect_smooth()].
#' @param risk_type what kind of measure should be used (see details).
#' @param ... not used at the moment
#' @return logical raster, `NA` for empty cells: [terra::SpatRaster-class] for a `sdc_rast`,
#' [raster::raster()] for a `sdc_raster`.
#' @export
#' @family sensitive
#' @example ./example/is_sensitive.R
is_sensitive <- function(x, ...){
  UseMethod("is_sensitive")
}

#' @rdname is_sensitive
#' @export
is_sensitive.sdc_raster <- function(
  x,
  max_risk  = x$max_risk,
  min_count = x$min_count,
  risk_type = x$risk_type,
  ...
){
  r_risk <- disclosure_risk(x, risk_type = risk_type)

  r <- x$value
  sensitive <- r_risk > max_risk | r$count < (r$scale*min_count)
  names(sensitive) <- "sensitive"
  #raster::colortable(sensitive) <- c("white", "red")
  sensitive
}

#' @rdname is_sensitive
#' @export
is_sensitive.sdc_rast <- function(
  x,
  max_risk  = x$max_risk,
  min_count = x$min_count,
  risk_type = x$risk_type,
  ...
){
  sensitive <- cell_sensitive(
    cell_values(x),
    max_risk = max_risk,
    min_count = min_count,
    risk_type = check_risk_type(x, risk_type)
  )
  terra::rast(x$value, nlyrs = 1, names = "sensitive", vals = sensitive)
}

# v: data.frame with cell values
cell_sensitive <- function(v, max_risk, min_count, risk_type){
  # after smoothing: the number of records that contribute to a cell.
  # otherwise scale: part of the block that a cell stands for.
  count <- if (is.null(v$contributors)) v$count / v$scale else v$contributors

  # the tolerance prevents that a count equal to min_count is sensitive because of rounding
  cell_risk(v, risk_type) > max_risk | count < min_count * (1 - 1e-9)
}
