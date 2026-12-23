#' Protect a raster with  a quadtree method.
#'
#' `protect_quadtree` reduces sensitivy by aggregating sensisitve cells with its
#'  three neighbors, and does this recursively until no sensitive cells are
#'  left or when the maximum zoom levels has been reached.
#'
#' This implementation generalizes the method as described by Suñé et al., in
#' which there is no
#' risk function, and only a  `min_count` to determine sensitivity.
#' Furthermore the method the article
#' only handles count data (`x$value$count`), not mean or summed values.
#' Currently the translation feature of the article is not (yet) implemented,
#' for the original method does not take the `disclosure_risk` into account.
#'
#' @param x [sdc_rast()] or [sdc_raster()] object to be protected.
#' @param max_zoom `numeric`, restricts the number of zoom steps and thereby the max resolution for the
#' blocks. Each step will zoom with a factor of 2 in x and y so the max resolution = resolution * 2^max_zoom.
#' @inheritParams is_sensitive
#' @param ... for a `sdc_raster` passed on to [is_sensitive()], otherwise not used.
#' @return object of the same class as `x`, in which sensitive cells have been recursively aggregated until not sensitive or
#' when max_zoom has been reached. For a `sdc_rast` layer `zoom` contains the zoom step of each cell.
#' @export
#' @example ./example/protect_quadtree.R
#' @family protection methods
#' @references Suñé, E., Rovira, C., Ibáñez, D., Farré, M. (2017).
#' Statistical disclosure control on visualising geocoded population data using
#' a structure in quadtrees, NTTS 2017
protect_quadtree <- function(x, ...){
  UseMethod("protect_quadtree")
}

#' @rdname protect_quadtree
#' @export
protect_quadtree.sdc_raster <- function(x, max_zoom = Inf, ...){
  # copy the object
  sdc <- x

  zoom <- seq_len(floor(log(min(nrow(x$value), ncol(x$value)), 2)))
  zoom <- zoom[zoom <= max_zoom]

  for (fact in 2^zoom){
    # logical
    z1 <- sdc$value

    #sdc1$value <- z1
    z1$sens <- is_sensitive(sdc, ...)

    # stopping criterium, thanks to Martin Moehler
    if (max(z1$sens[], na.rm = TRUE) < 1){
      break
    }

    #
    z1$area <- 1
    # use scale to adjust count?
    #z1 <- subset(z1, c("sum", "count", "sens", "scale"))

    # not sure if we should do a rescaling of sum and count with scale (if that is sdc$scale)
    z2 <- raster::aggregate(z1[[c("sum", "count", "sens", "area")]], fact=fact, fun=sum) #

    # bigger area, so rescale
    z2$sum <- z2$sum/z2$area
    z2$count <- z2$count/z2$area

    if (sdc$type == "numeric"){
      # blocks are nested, so use the original values: the values in sdc may
      # already have been divided by the area in a previous zoom step.
      z2$max <- raster::aggregate(x$value$max, fact = fact, fun = max) / z2$area
      z2$max2 <- aggregate_max2(x$value, fact = fact) / z2$area
    }
    # reorder z1 to have same order as z2, implicitly dropping "mean'
    z1 <- z1[[c(names(z2), "scale")]]

    #only take value that were sensitive
    z2 <- raster::mask(z2, mask = z2$sens, maskvalue=0)
    z2 <- raster::disaggregate(z2, fact=fact)
    z2$scale <- 1 / z2$area

    # crop needed because aggregate might have changed the raster size
    z2 <- raster::crop(z2, z1)
    z2 <- raster::cover(z2, z1)

    # thanks to Michael Buchner
    names(z2) <- names(z1)

    sdc$value$sum <- z2$sum
    sdc$value$count <- z2$count
    sdc$value$scale <- z2$scale

    # not directly necessary to do here, but helps in debugging
    sdc$value$mean <- mean(sdc)

    if (sdc$type == "numeric"){
      sdc$value$max = z2$max
      sdc$value$max2 = z2$max2
    }
  }

  # last check: if a lowest detail block is still sensitive, replace it with its highest detail.
  sens <- is_sensitive(sdc, ...)
  sdc$value$sens <- sens
  # value <- raster::mask(x$value, sens, maskvalue = 0)
  # value <- raster::cover(value, sdc$value)
  # sdc$value <- value

  # adjust scale
  sdc
}

#' @rdname protect_quadtree
#' @export
protect_quadtree.sdc_rast <- function(
  x,
  max_zoom = Inf,
  max_risk = x$max_risk,
  min_count = x$min_count,
  risk_type = x$risk_type,
  ...
){
  assert_known_support(x)
  risk_type <- check_risk_type(x, risk_type)
  nr <- terra::nrow(x$value)
  nc <- terra::ncol(x$value)
  base <- base_scale(x)

  v <- cell_values(x)
  if (is.null(v$zoom)){
    v$zoom <- 0
  }
  # removed cells do not contribute
  v$zoom[is.na(v$zoom)] <- 0
  if (!is_spread(x)){
    x$data <- records_in_use(x)
  }

  zoom <- seq_len(floor(log2(min(nr, nc))))
  zoom <- zoom[zoom <= max_zoom]

  for (z in zoom){
    sensitive <- cell_sensitive(
      v,
      max_risk = max_risk,
      min_count = min_count,
      risk_type = risk_type
    )
    sensitive <- sensitive %in% TRUE
    if (!any(sensitive)){
      break
    }

    block <- quad_block(nr, nc, fact = 2^z)
    # cells can already be part of a block of this size or larger
    merge <- block %in% block[sensitive] & v$zoom < z
    if (!any(merge)){
      next
    }

    b <- sum_blocks(v, block, n = max(block), records = countable(v$count, x))
    if (x$type == "numeric" && !is_spread(x)){
      # a record is within one block, so its contribution is known
      l <- largest_two(block[x$data$cell], x$data$value, n = max(block))
      b$max <- l$max
      b$max2 <- l$max2
    }

    # the values are spread evenly over the block
    size <- tabulate(block)
    for (n in value_layers(x)){
      v[[n]][merge] <- (b[[n]] / size)[block[merge]]
    }
    if (!is.null(b$contributors)){
      v$contributors[merge] <- b$contributors[block[merge]]
    }
    v$scale[merge] <- (base / size)[block[merge]]
    v$zoom[merge] <- z
    if (x$support == "cell"){
      x$support <- "block"
    }
  }
  x$value <- as_layers(v, x$value)
  x
}

# number of the quadtree block of each cell, counting from the upper left corner
quad_block <- function(nr, nc, fact){
  row <- rep(seq_len(nr) - 1, each = nc)
  col <- rep(seq_len(nc) - 1, times = nr)
  as.integer(row %/% fact * ceiling(nc / fact) + col %/% fact + 1)
}

# N <- 4
# r <- raster(extent( 0, N, 0, N), nrow=N, ncol=N)
# l <- list()
# l$sum <- r
# l$sum[] <- 1
# l$sum[1] <- 10
# l$sum[14] <- 5
# l$count <- r
# values(l$count) <- 10
# l$mean <- l$sum/l$count
#
#
# b1 <- brick(l)
# as.matrix(b1$count)
#
# sdc <- new_sdc_raster(b1, "logical", max_risk = 0.95, min_count=10, risk_type = "discrete")
# plot(sdc)
# plot(protect_quadtree(sdc))
