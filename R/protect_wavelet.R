#' Protect a raster with wavelets
#'
#' `protect_wavelet` decomposes the map into averages of blocks and details at different scales, and removes the
#' details that are not supported by enough records. The resolution of the result
#' thus depends on the local number of records: detailed in dense areas, and coarse in sparse areas.
#'
#' The `sum` and `count` layers are decomposed with a two-dimensional discrete wavelet
#' transform. At each scale there are three detail coefficients per block, one for each direction: x (left versus
#' right), y (top versus bottom) and diagonal. A detail compares two sides: the cells with a positive and those with
#' a negative weight. It is only kept when each side has at least `min_count` records.
#' The largest scale is `2^depth` cells.
#'
#' The `count` is transformed back without the details that were removed. The `mean` of a cell is the weighted mean
#' of the records with a positive weight in that cell, and `sum` is `count` times `mean`, rescaled to its original total. (Dividing a
#' transformed `sum` by a transformed `count` gives extreme values where these are almost zero.)
#'
#' A detail can be supported while one of the resulting cells is not. With `check = TRUE` it is therefore calculated
#' which records determine the value of each cell, with their weights. This is used for `min_count` and `max_risk` by
#' [is_sensitive()]. When this makes a cell sensitive, more details are removed (see `coarsen`). Places where
#' only the average at the largest scale is left can still be sensitive: use a larger `depth`, or remove
#' these cells with [remove_sensitive()] or [release_rast()].
#'
#' With `check = FALSE` only the details are judged. This is faster for large maps, but
#' **unsafe cells can remain in the result without being marked as sensitive**, and `max_risk` is not used for
#' a numeric variable. The only cells that are marked are those with less than `min_count` records at the largest scale.
#' The filters of the smooth wavelets cover many cells (64 for the finest details of "la8"), most of them with a small weight.
#' A small `min_weight` would count these records, and almost all details would be kept. The default is therefore
#' larger for `check = FALSE`.
#'
#' `min_count` and `max_risk` are used in the transformation, so set these before calling `protect_wavelet`.
#'
#' Protection methods can be combined: `protect_wavelet` can be used after another method, and the other methods after
#' `protect_wavelet` with `check = TRUE` and `clip = TRUE`. Each step starts from the result of the previous step. A
#' record is then part of several cells, so its contribution to a cell is not known exactly: an upper bound is used, which
#' can mark more cells as sensitive than necessary.
#'
#' The method is experimental, its details may change.
#'
#' @section Wavelets:
#' - "haar": each scale consists of blocks. The result is blocky, like that of [protect_quadtree()].
#' - "la8": smooth wavelet that is often used for images. A record can influence cells at a distance of almost
#' `7 * 2^depth` cells, mostly with a small weight. With `check = TRUE` this is much slower than "haar".
#' - "db2", "db4": wavelets of Daubechies, between these two in smoothness.
#' @param x [sdc_rast()] object to be protected.
#' @param wf `character`, name of the wavelet: "la8", "haar", "db2" or "db4".
#' @param depth `integer`, number of scales. The filters of the smooth wavelets are wide, so these need fewer scales than
#' "haar". A larger `depth` gives fewer sensitive cells, but a smoother map.
#' @param check `logical`, should be calculated which records determine each cell? See details.
#' @param coarsen `logical`, should also details be removed that result in a sensitive cell? For each sensitive
#' cell the finest details are removed, until the cell is not sensitive or only the average at the largest scale is left.
#' If `FALSE` more details are kept, but also more sensitive cells. Needs `check = TRUE`. For "haar" this is also done for
#' cells with at least `min_count` records that would get a count of zero (or less), so these stay on the map.
#' @param clip `logical`, removing details can result in small negative values. If `TRUE` these are
#' set to zero, after which the map is rescaled to its original total.
#' @param empty_na `logical`, should cells with a count of zero be `NA`? Otherwise their `sum` and `count` are 0. A
#' cell with records of which the sum is zero is always 0.
#' @param weighted `logical`, how to count the records that determine a cell:
#' `FALSE` counts each record as 1, `TRUE` counts it as its weight divided by the largest weight in the cell. The
#' latter is stricter. Also used for the support of the details.
#' @param min_weight `numeric`, records with a weight of less than `min_weight` times the largest weight are not counted.
#' It is used for the details and for the cells. The default is larger for `check = FALSE`, see details.
#' @param ... not used at the moment
#' @return [sdc_rast()] object
#' @example ./example/protect_wavelet.R
#' @export
#' @family protection methods
protect_wavelet <- function(x, ...){
  UseMethod("protect_wavelet")
}

#' @rdname protect_wavelet
#' @export
protect_wavelet.sdc_rast <- function(
  x,
  wf = c("la8", "haar", "db2", "db4"),
  depth = if (wf == "haar") 4 else 2,
  check = TRUE,
  coarsen = TRUE,
  clip = TRUE,
  empty_na = TRUE,
  weighted = FALSE,
  min_weight = if (isTRUE(check)) 0.01 else 0.3,
  ...
){
  wf <- match.arg(wf)
  assert_known_support(x)
  if (!is_spread(x)){
    x$data <- records_in_use(x)
  }

  v <- cell_values(x)
  nr <- terra::nrow(x$value)
  nc <- terra::ncol(x$value)
  numeric <- x$type == "numeric"
  layer <- function(l){
    l[is.na(l)] <- 0
    to_matrix(l, x$value)
  }
  sums <- layer(v$sum)
  count <- layer(v$count)
  # after another protection method a record can be in several cells
  records <- countable(count, x)
  contributors <- layer(cell_contributors(x))

  # The transform needs a multiple of 2^depth. The extra cells are copies of cells within the raster, so
  # there is no detail at the border.
  rows <- extend_index(nr, depth, wf)
  cols <- extend_index(nc, depth, wf)
  transform <- function(m, keep){
    m <- wavelet_filter(m[rows$index, cols$index, drop = FALSE], keep, depth, wf)
    from_matrix(m[rows$raster, cols$raster, drop = FALSE])
  }

  support <- wavelet_support(records, contributors, rows$index - 1L, cols$index - 1L, depth, wf, min_weight, weighted)
  keep <- (support >= x$min_count) * 1
  # the average at the largest scale is always needed
  average <- list(seq_len(nrow(keep) / 2^depth), seq_len(ncol(keep) / 2^depth))
  keep[average[[1]], average[[2]]] <- 1

  # contributions to the given cells, by column
  contributions <- function(keep, cells){
    l <- wavelet_contributions(
      sums,
      count,
      records,
      contributors,
      if (numeric) layer(v$max) else 0 * count,
      if (numeric) layer(v$max2) else 0 * count,
      keep,
      rows$index - 1L,
      cols$index - 1L,
      rows$raster[1] - 1L,
      cols$raster[1] - 1L,
      cells - 1L,
      depth,
      wf,
      min_weight,
      weighted
    )
    if (x$support != "cell"){
      # a record is in several cells, so its contributions have to be added
      l[c("max", "max2")] <- bound_two(l$added_max, l$added_max2, l$sum)
    }
    l
  }

  reconstruct <- function(keep, l){
    out <- data.frame(sum = 0, count = transform(count, keep))
    # rounding errors of the transform
    out$count[abs(out$count) < 1e-9 * max(abs(out$count))] <- 0
    if (isTRUE(clip)){
      out$count <- pmax(out$count, 0)
    }

    # The mean uses the records with a positive weight: with negative weights sum and count
    # can cancel out, which results in extreme values.
    weight <- from_matrix(l$count)
    scale <- ifelse(weight > 0, out$count / weight, 0)
    out$sum <- from_matrix(l$sum) * scale
    total <- rescale_factor(v$sum, out$sum)
    out$sum <- out$sum * total
    scale <- scale * total
    out$count <- out$count * rescale_factor(v$count, out$count)
    if (isTRUE(clip) && !numeric){
      # a fraction is at most 1
      out$sum <- cap_sum(out$sum, out$count)
    }

    out$contributors <- from_matrix(l$contributors)
    if (numeric && !is.null(l$max)){
      out$max <- from_matrix(l$max) * scale
      out$max2 <- from_matrix(l$max2) * scale
    }
    # no records or a count of zero, so there is nothing to disclose
    out[out$contributors == 0 | out$count == 0, intersect(names(out), c("contributors", "max", "max2"))] <- NA
    out$scale <- base_scale(x)
    out
  }

  l <- contributions(keep, seq_len(nr * nc))
  if (!isTRUE(check)){
    # the number of records at the largest scale
    n <- support[average[[1]], average[[2]], drop = FALSE]
    l$contributors <- n[
      nearest_average(rows$raster, depth, wf, nrow(n)),
      nearest_average(cols$raster, depth, wf, ncol(n)),
      drop = FALSE
    ]
    l$max <- l$max2 <- NULL
  }
  out <- reconstruct(keep, l)

  while (isTRUE(check) && isTRUE(coarsen)){
    sensitive <- cell_sensitive(
      out,
      max_risk = x$max_risk,
      min_count = x$min_count,
      risk_type = x$risk_type
    )
    if (wf == "haar"){
      # A cell with enough records should not disappear. The smooth wavelets have few of these cells, and would
      # lose much more detail.
      sensitive <- sensitive | (from_matrix(contributors) >= x$min_count & out$count <= 0)
    }
    cell <- which(sensitive)
    fewer <- remove_finest(
      keep,
      rows$raster[(cell - 1) %/% nc + 1] - 1L,
      cols$raster[(cell - 1) %% nc + 1] - 1L,
      depth,
      wf,
      part = 0.25
    )
    if (identical(fewer$keep, keep)){
      break
    }
    keep <- fewer$keep
    # other cells did not change
    cells <- which(fewer$touched[rows$raster, cols$raster] == 1)
    new <- contributions(keep, cells)
    for (n in names(l)){
      l[[n]][cells] <- new[[n]][cells]
    }
    out <- reconstruct(keep, l)
  }

  if (isTRUE(empty_na)){
    # not earlier, it should not change the protection
    out[out$count == 0, names(out) != "scale"] <- NA
  }
  x$value <- as_layers(out, x$value)
  x$support <- if (isTRUE(check) && isTRUE(clip)) "wavelet" else "unknown"
  x
}

#' @export
protect_wavelet.sdc_raster <- function(x, ...){
  stop("protect_wavelet needs a sdc_rast object, use sdc_rast() instead of sdc_raster().", call. = FALSE)
}

# Extends 1:n to a multiple of 2^depth. Returns the original index of each position, and the positions of the raster.
extend_index <- function(n, depth, wf){
  size <- 2^depth
  if (wf != "haar"){
    # A filter covers several blocks, so the raster is mirrored on both sides, far enough to
    # prevent that opposite borders influence each other.
    reach <- length(wavelet_scaling(depth, wf)) - 1
    before <- ceiling(reach / size) * size
    total <- ceiling((before + n + reach) / size) * size
    i <- (seq_len(total) - 1 - before) %% (2 * n)
    i <- ifelse(i < n, i, 2 * n - 1 - i)
    return(list(index = as.integer(i + 1), raster = as.integer(before + seq_len(n))))
  }

  # Haar: if half of a block (of any scale) is outside of the raster, it is a copy of the other half.
  inside <- function(i){
    while (i >= n){
      # the smallest block that is partly within the raster
      block <- 2
      while (i %/% block * block >= n){
        block <- 2 * block
      }
      i <- i - block / 2
    }
    i
  }
  i <- seq_len(ceiling(n / size) * size) - 1
  list(index = as.integer(vapply(i, inside, numeric(1)) + 1), raster = seq_len(n))
}

# number of the average at the largest scale with the largest weight at a position
nearest_average <- function(position, depth, wf, n){
  f <- abs(wavelet_scaling(depth, wf))
  k <- (position - 1) %/% 2^depth
  offset <- (position - 1) %% 2^depth
  # an average that starts s blocks earlier
  s <- seq(0, (length(f) - 1) %/% 2^depth)
  best <- vapply(offset, function(o) s[which.max(f[o + s * 2^depth + 1])], numeric(1))
  (k - best) %% n + 1
}

# factor that restores the total of a layer
rescale_factor <- function(old, new){
  total <- sum(new, na.rm = TRUE)
  if (total > 0) sum(old, na.rm = TRUE) / total else 1
}

# limits sum to count, and distributes what is cut off over the other cells, so the total stays the same
cap_sum <- function(sum, count){
  total <- sum(sum)
  for (i in 1:100){
    sum <- pmin(sum, count)
    free <- sum < count
    left <- total - sum(sum)
    if (left <= 1e-9 * total || sum(sum[free]) <= 0){
      break
    }
    sum[free] <- sum[free] * (1 + left / sum(sum[free]))
  }
  pmin(sum, count)
}
