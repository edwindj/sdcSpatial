#' Protect a raster by using larger cells
#'
#' `protect_coarsen` reduces the sensitivity by aggregating all cells into larger cells. The method
#' for `aggregate` does the same.
#' @param x [sdc_rast()] or [sdc_raster()] object to be protected.
#' @param fact `integer`, number of cells that are combined in the x and y direction.
#' @param ... passed on to `aggregate`
#' @return object of the same class as `x`, with a lower resolution.
#' @export
#' @example ./example/protect_coarsen.R
#' @family protection methods
protect_coarsen <- function(x, fact = 2, ...){
  UseMethod("protect_coarsen")
}

#' @rdname protect_coarsen
#' @export
protect_coarsen.sdc_raster <- function(x, fact = 2, ...){
  aggregate(x, fact = fact, ...)
}

#' @rdname protect_coarsen
#' @export
protect_coarsen.sdc_rast <- function(x, fact = 2, ...){
  aggregate(x, fact = fact, ...)
}

#' @export
#' @importFrom stats aggregate
aggregate.sdc_raster <- function(x, fact = 2, ...){
  # copy sdc_raster info
  x_agg <- x
  value <- raster::aggregate( x$value[[c("sum", "count")]]
                            , fact = fact, fun = "sum")
  value$mean <- value$sum / value$count
  if (x$type == "numeric"){
    value$max <- raster::aggregate(x$value$max, fact = fact, fun = "max")
    value$max2 <- aggregate_max2(x$value, fact = fact)
  }
  value$scale <- raster::aggregate(x$value$scale, fact = fact, fun = "mean")
  value <- value[[intersect(names(x$value), names(value))]]

  x_agg$value <- value
  #x_agg$scale <- 1 #TODO fix scale
  x_agg
}

#' @export
aggregate.sdc_rast <- function(x, fact = 2, ...){
  assert_known_support(x)
  r <- terra::aggregate(terra::rast(x$value, nlyrs = 1), fact = fact)
  old <- cell_values(x)
  xy <- terra::xyFromCell(x$value, seq_len(nrow(old)))
  block <- terra::cellFromXY(r, xy)

  if (x$support == "cell"){
    # removed cells stay out of the result
    x$data <- records_in_use(x)
    d <- x$data
    d$cell <- block[d$cell]
    v <- cell_values_from_points(d, r)
  } else {
    old$contributors <- cell_contributors(x)
    v <- sum_blocks(old, block, n = terra::ncell(r), records = countable(old$count, x))
    x$support <- spread_support(x)
  }
  # min_count applies to an original cell, or to a new cell if that is larger
  scale <- base_scale(x) * tabulate(block, nbins = terra::ncell(r))
  v$scale <- pmin(1, scale)

  x$data <- data.table::copy(x$data)
  data.table::set(x$data, j = "cell", value = block[x$data$cell])
  data.table::setkeyv(x$data, "cell")
  x$value <- as_layers(v, r)
  x
}

# second largest contribution per block: either the second largest `max` or the
# largest `max2` of its cells.
aggregate_max2 <- function(value, fact){
  m <- raster::aggregate(value$max, fact = fact, fun = max2)
  m2 <- raster::aggregate(value$max2, fact = fact, fun = max)
  max(m, m2, na.rm = TRUE)
}

# prod <- sdc_raster(enterprises, enterprises$production)
# x <- prod
# aggregate(prod)
# aggregate(x, fact = 4)
# fined <- sdc_raster(enterprises, enterprises$fined, min_count=5)
# x <- fined
# aggregate(x)
