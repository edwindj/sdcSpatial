# Helpers for the layers of a sdc_rast. The layers are handled as a data.frame with a row per
# cell, in the order of terra: by row, from north to south.

cell_values <- function(x){
  as.data.frame(terra::values(x$value))
}

# How the records are related to the cells, `x$support`:
# - "cell": each record is in one cell.
# - "block": each record is in one block of protect_quadtree.
# - "kernel": a record is in several cells, its parts in `count` add to at most 1.
# - "wavelet": a record is in several cells, its parts in `count` can add to more than 1.
# - "unknown": protect_wavelet without check or clip, the contribution of records is not known.
assert_known_support <- function(x){
  if (x$support == "unknown"){
    stop(
      "this is only possible after protect_wavelet with check = TRUE and clip = TRUE.",
      call. = FALSE
    )
  }
}

is_spread <- function(x){
  x$support %in% c("kernel", "wavelet")
}

# support after a record has been spread over several cells
spread_support <- function(x){
  if (x$support == "wavelet") "wavelet" else "kernel"
}

# Count that can be added over cells to get a lower bound for the number of different records.
countable <- function(count, x){
  if (x$support == "wavelet") 0 * count else count
}

# layers that contain (part of) the values of records
value_layers <- function(x){
  c("sum", "count", if (x$type == "numeric") c("max", "max2"))
}

# creates the raster layers from cell values, r supplies the geometry
as_layers <- function(v, r){
  # no mean without records
  v$mean <- ifelse(v$count > 0, v$sum / v$count, NA)
  layers <- intersect(c("sum", "count", "mean", "max", "max2", "contributors", "scale", "zoom"), names(v))
  v <- as.matrix(v[layers])
  dimnames(v) <- list(NULL, layers)
  terra::rast(r, nlyrs = length(layers), names = layers, vals = v)
}

# Number of different records that contribute to each cell.
cell_contributors <- function(x){
  v <- cell_values(x)
  if (is.null(v$contributors)){
    # scale: part of the count of a block that is in this cell
    v$count / v$scale * base_scale(x)
  } else {
    v$contributors
  }
}

cell_values_from_points <- function(data, r){
  as.data.frame(terra::values(rasterize_points(data, r)))
}

# records of cells that have not been removed
records_in_use <- function(x){
  removed <- is.na(cell_values(x)$sum)
  # within [ ] of a data.table x is the column with coordinates
  keep <- !removed[x$data$cell]
  x$data[keep, ]
}

# The scale of a cell before it became part of a quadtree block. This is the same for all cells.
base_scale <- function(x){
  v <- cell_values(x)
  size <- 1
  if (!is.null(v$zoom)){
    zoom <- ifelse(is.na(v$zoom), 0, v$zoom)
    size <- rep(1, nrow(v))
    for (z in setdiff(unique(zoom), 0)){
      block <- quad_block(terra::nrow(x$value), terra::ncol(x$value), fact = 2^z)
      size[zoom == z] <- tabulate(block)[block[zoom == z]]
    }
  }
  scale <- (v$scale * size)[!is.na(v$scale)]
  if (length(scale)) max(scale) else 1
}

# total per block, `max` and `max2` are upper bounds, `contributors` is a lower bound
# records: see countable
sum_blocks <- function(v, block, n, records = v$count){
  total <- function(l) group_sum(l, block, n = n)
  b <- data.frame(sum = total(v$sum), count = total(v$count))
  if (!is.null(v$max)){
    l <- bound_two(total(v$max), total(v$max2), b$sum)
    b$max <- l$max
    b$max2 <- l$max2
  }
  if (!is.null(v$contributors)){
    # see kernel_contributors
    l <- largest_two(block, v$contributors, n = n)
    b$contributors <- pmax(total(records), l$max, na.rm = TRUE)
  }
  b[b$count <= 0, ] <- NA
  b
}

# Upper bounds for the two largest contributions, when a record can be in several cells and
# max and max2 have been added over these cells:
# - the largest contribution is at most the added max
# - together the two largest are at most the added max + max2
bound_two <- function(max, max2, sum){
  second <- pmin(max, (max + max2) / 2)
  list(max = pmin(max, sum), max2 = pmin(second, sum))
}

to_matrix <- function(l, r){
  matrix(l, nrow = terra::nrow(r), ncol = terra::ncol(r), byrow = TRUE)
}

from_matrix <- function(m){
  as.vector(t(m))
}
