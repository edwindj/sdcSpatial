#' Create a SpatRaster at a certain resolution
#'
#' Utility function to generate a raster at a certain resolution, of which the
#' extent is rounded to a multiple of the resolution.
#' @param xy `data.frame` with columns `x` and `y`
#' @param res desired resolution (default 200), one number or one for `x` and `y` each.
#' @param crs coordinate reference system
#' @return [terra::SpatRaster-class] object without values
#' @keywords internal
create_rast <- function(xy, res = 200, crs = ""){
  if (!length(res) %in% 1:2 || !all(is.finite(res)) || any(res <= 0)){
    stop("the resolution 'r' must be positive.", call. = FALSE)
  }
  res <- rep_len(res, 2)

  lower <- floor(c(min(xy$x), min(xy$y)) / res)
  upper <- ceiling(c(max(xy$x), max(xy$y)) / res)
  # all points can be on the same grid line
  upper <- pmax(upper, lower + 1)

  terra::rast(
    nrows = upper[2] - lower[2],
    ncols = upper[1] - lower[1],
    xmin = lower[1] * res[1],
    xmax = upper[1] * res[1],
    ymin = lower[2] * res[2],
    ymax = upper[2] * res[2],
    crs = crs
  )
}
