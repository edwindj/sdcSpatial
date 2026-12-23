#' Create kde density version of a raster
#'
#' Create kde density version of a raster
#' @param x [terra::SpatRaster-class] or `raster::raster()` object
#' @param bw bandwidth
#' @param smooth_fact `integer`, disaggregate factor to have a
#' better smoothing
#' @param keep_resolution `integer`, should the returned map have same
#' resolution as `x` or keep the disaggregated raster resulting from
#' `smooth_fact`?
#' @param na.rm should the `NA` value be removed from the raster?
#' @param pad should the data be padded?
#' @param padValue what should the padding value be?
#' @param type what is the type of smoothing (see `raster::focal()`)
#' @param ... passed through to [raster::focal()] for a `raster`, otherwise not used.
#' @return raster of the same class as `x`. For a `SpatRaster` the sum of each layer is preserved,
#' and empty cells count as 0.
#' @param threshold cells with a lower (weighted) value of this threshold will be removed.
#' @export
smooth_raster <- function(x, ...){
  UseMethod("smooth_raster")
}

#' @rdname smooth_raster
#' @export
smooth_raster.Raster <- function(
  x,
  bw              = raster::res(x),
  smooth_fact     = 5,
  keep_resolution = TRUE,
  na.rm           = TRUE,
  pad             = TRUE,
  padValue        = NA,
  threshold       = NULL,
  type            = c("Gauss", "circle", "rectangle"),
  ...
){
  if (any(bw < raster::res(x))){
    warning("bandwidth 'bw' is smaller than resolution.")
    return(x)
  }

  x_s <- raster::disaggregate(x, smooth_fact)

  type <- match.arg(type)
  w <- raster::focalWeight(x_s, bw, type = type)
  x_s$scale <- w[1,1] * x_s$scale

  # loop through the layers in the brick
  for (n in names(x_s)){
    if (n %in% c("scale", "mean")){
      next
    }
    x_s[[n]] <- raster::focal(x_s[[n]], w = w, na.rm = na.rm, pad = pad, ...)
  }

  if (isTRUE(keep_resolution)){
    x_s <- raster::aggregate(x_s, fact = smooth_fact, fun=mean)
  }

  if (is.numeric(threshold)){
    is.na(x_s) <- x_s < threshold
  }
  x_s
}

#' @rdname smooth_raster
#' @export
smooth_raster.SpatRaster <- function(
  x,
  bw = terra::res(x),
  smooth_fact = 5,
  keep_resolution = TRUE,
  threshold = NULL,
  type = c("Gauss", "circle"),
  ...
){
  type <- match.arg(type)
  if (any(bw < terra::res(x))){
    warning("bandwidth 'bw' is smaller than resolution.", call. = FALSE)
    return(x)
  }
  if (!isTRUE(keep_resolution)){
    x <- terra::disagg(x, fact = smooth_fact) / smooth_fact^2
  }

  make_kernel <- switch(type, Gauss = gauss_kernel, circle = circle_kernel)
  passes <- make_kernel(bw, terra::res(x))

  v <- terra::values(x)
  v[is.na(v)] <- 0
  for (n in seq_len(ncol(v))){
    m <- to_matrix(v[, n], x)
    for (k in passes){
      m <- kernel_sum(m, k)
    }
    v[, n] <- from_matrix(m)
  }
  if (is.numeric(threshold)){
    is.na(v) <- v < threshold
  }
  terra::rast(x, vals = v)
}

smooth <- function(...){
  .Deprecated("smooth_raster")
  smooth_raster(...)
}
