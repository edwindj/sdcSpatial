#' Calculate the sensitivity at x,y locations.
#'
#' Calculate the sensitivity at x,y locations.
#' A typical use is to calculate the sensitivity for each of the locations `x`
#' was created with (see example).
#' @param x [sdc_rast()] or [sdc_raster()] object
#' @param xy matrix of x and y coordinates, or a spatial points object, see [sdc_rast()].
#' @param ... passed on to [is_sensitive()]
#' @return `logical` vector with the sensitivity at each point.
#' @example ./example/is_sensitive_at.R
#' @family sensitive
#' @export
is_sensitive_at <- function(x, xy, ...){
  UseMethod("is_sensitive_at")
}

#' @rdname is_sensitive_at
#' @export
is_sensitive_at.sdc_raster <- function(x, xy, ...){
  assert_sdc_raster(x)
  sens <- is_sensitive(x, ...)
  as.logical(raster::extract(sens, xy))
  # cell <- raster::cellFromXY(sens, xy)
  # sens[cell]
}

#' @rdname is_sensitive_at
#' @export
is_sensitive_at.sdc_rast <- function(x, xy, ...){
  as.logical(extract_at(is_sensitive(x, ...), xy))
}

# values of a one layer SpatRaster at points
extract_at <- function(r, xy){
  cell <- terra::cellFromXY(r, as.matrix(read_coords(xy)$xy))
  terra::values(r)[cell, 1]
}
