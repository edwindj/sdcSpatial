#' Protect a raster by averaging over the neighborhood
#'
#' Each cell is spread evenly over the cells within a distance `radius`. For a `sdc_rast` `min_count` is compared
#' with the number of records within this distance.
#' @param x [sdc_rast()] or [sdc_raster()] object to be protected
#' @param radius of the neighborhood to take, in the units of the map
#' @param ... not used at the moment
#' @return object of the same class as `x`
#' @example ./example/protect_neighborhood.R
#' @export
protect_neighborhood <- function(x, ...){
  UseMethod("protect_neighborhood")
}

#' @rdname protect_neighborhood
#' @export
protect_neighborhood.sdc_raster <- function(x, radius = 10 * raster::res(x$value)[1], ...){
  assert_sdc_raster(x)

  r <- x$value
  # TODO adjust for keep_resolution
  r <- smooth_raster(r, bw = radius, type = "circle")
  r$mean <- r$sum / r$count
  x$value <- r
  x
}

#' @rdname protect_neighborhood
#' @export
protect_neighborhood.sdc_rast <- function(x, radius = 10 * terra::res(x$value)[1], ...){
  if (any(radius < terra::res(x$value))){
    warning("'radius' is smaller than resolution.", call. = FALSE)
    return(x)
  }
  spread(x, circle_kernel(radius, terra::res(x$value)))
}


## testing
# x <- sdc_raster(enterprises, "production")
# x_n <- protect_neighborhood(x, radius = 600)
# plot(x_n)
