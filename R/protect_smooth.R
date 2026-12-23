#' Protect a raster by smoothing
#'
#' `protect_smooth` reduces the sensitivity by applying a Gaussian smoother,
#' making the values less localized.
#'
#' The sensitivity of a raster can be decreased by applying a kernel density smoother as
#' argued by de Jonge et al. (2016) and de Wolf et al. (2018). Smoothing spatially spreads
#' localized values, reducing the risk for location disclosure. Note that
#' smoothing often visually enhances detection of spatial patterns.
#' The kernel applied is a Gaussian kernel with a bandwidth `bw` supplied by the user.
#' The smoother acts upon the `x$value$count` and `x$value$sum`
#' from which a new `x$value$mean` is derived.
#'
#' For a `sdc_rast` the total `sum` and `count` of the map are preserved, also near the border. The disclosure
#' risk is calculated from the largest contributions to a smoothed cell, and `min_count` is compared with
#' the number of records that contribute to it (layer `contributors`): the records within
#' the kernel, which ends at 3 times the bandwidth in the x and y direction. This is stricter than for a
#' `sdc_raster`, for which `min_count` has hardly any effect after smoothing.
#'
#' The weight of a record decreases with its distance. A cell can thus have enough
#' contributors, while just a few of them determine its value. Use `weighted = TRUE` to take this into account,
#' especially for a logical variable, for which there is no check on dominance.
#'
#' For a `sdc_rast` the calculations use multiple threads, see `RcppParallel::setThreadOptions()` to limit the number.
#'
#' @param x [sdc_rast()] or [sdc_raster()] object to be protected.
#' @param bw bandwidth: standard deviation of the kernel, in the units of the map.
#' @param smooth_fact `integer`, only used for `keep_resolution = FALSE`: the cells of the result
#' are `smooth_fact` times smaller in both directions.
#' @param keep_resolution `logical`, should the result have the same resolution as `x`?
#' @param weighted `logical`, how to count the records that contribute to a cell (`sdc_rast` only):
#' `FALSE` counts each record as 1, `TRUE` counts it as its kernel weight
#' divided by the weight in the center of the kernel. The latter is stricter.
#' @param ... for a `sdc_raster` passed on to [smooth_raster()], otherwise not used.
#' @return object of the same class as `x`.
#' @example ./example/protect_smooth.R
#' @export
#' @family protection methods
#' @references de Jonge, E., & de Wolf, P. P. (2016, September).
#' Spatial smoothing and statistical disclosure control.
#' In International Conference on Privacy in Statistical Databases
#' (pp. 107-117). Springer, Cham.
#' @references de Wolf, P. P., & de Jonge, E. (2018, September).
#' Safely Plotting Continuous Variables on a Map. In International Conference
#' on Privacy in Statistical Databases (pp. 347-359). Springer, Cham.
protect_smooth <- function(x, ...){
  UseMethod("protect_smooth")
}

#' @rdname protect_smooth
#' @export
protect_smooth.sdc_raster <- function(
  x,
  bw = raster::res(x$value),
  ...
){
  assert_sdc_raster(x)

  r <- x$value

  # # check if this is copy or reference
  # w <- raster::focalWeight(r$count, d = bw, type="Gaus")
  #
  # # currently choosing center: maybe off center is a better idea
  # #x$scale <- x$scale * w[ceiling(nrow(w)/4), ceiling(ncol(w)/4)]
  # x$scale <- x$scale * w[1,1]

  # TODO adjust for keep_resolution
  r <- smooth_raster(r, bw = bw, ...)
  # mean should be recalculated
  r$mean <- r$sum / r$count
  x$value <- r
  x
}

#' @rdname protect_smooth
#' @export
protect_smooth.sdc_rast <- function(
  x,
  bw = terra::res(x$value),
  smooth_fact = 5,
  keep_resolution = TRUE,
  weighted = FALSE,
  ...
){
  if (any(bw < terra::res(x$value))){
    warning("bandwidth 'bw' is smaller than resolution.", call. = FALSE)
    return(x)
  }
  if (!isTRUE(keep_resolution)){
    x <- refine(x, fact = smooth_fact)
  }
  spread(x, gauss_kernel(bw, terra::res(x$value)), weighted = weighted)
}
