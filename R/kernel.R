# A kernel is a list of passes that are applied after each other. A pass is a data.frame with
# offsets (row, col) and weights that sum to 1.

gauss_kernel <- function(bw, res){
  h <- rep_len(bw, 2) / res
  weights <- function(h){
    k <- seq(-ceiling(3 * h), ceiling(3 * h))
    w <- exp(-0.5 * k^2 / h^2)
    list(k = k, w = w / sum(w))
  }
  x <- weights(h[1])
  y <- weights(h[2])
  list(
    data.frame(row = 0, col = x$k, w = x$w),
    data.frame(row = y$k, col = 0, w = y$w)
  )
}

circle_kernel <- function(radius, res){
  n <- floor(radius / res)
  k <- expand.grid(row = -n[2]:n[2], col = -n[1]:n[1])
  k <- k[(k$row * res[2])^2 + (k$col * res[1])^2 <= radius^2, ]
  k$w <- 1 / nrow(k)
  list(k)
}

# Applies a pass to a matrix. With normalize the total is preserved: what falls outside of the
# raster is divided over the cells within.
kernel_sum <- function(m, k, normalize = TRUE){
  kernel_sum_cpp(m, k$row, k$col, k$w, normalize = normalize)
}

# the two largest weighted contributions, same as kernel_sum but with maximum instead of sum
kernel_max <- function(max, max2, k, normalize = TRUE){
  kernel_max_cpp(max, max2, k$row, k$col, k$w, normalize = normalize)
}

# Number of records that contribute to a cell. If weighted, a record counts for its kernel weight
# relative to that of the center.
#
# This is exact when each record is in one cell. Otherwise it is a lower bound, the largest of:
# - the added count: at most 1 for each record
# - the contributors of one of the cells within reach
kernel_contributors <- function(count, contributors, passes, weighted = FALSE){
  for (k in passes){
    k$w <- if (weighted) k$w / max(k$w) else 1
    count <- kernel_sum(count, k, normalize = FALSE)
    contributors <- kernel_max(contributors, 0 * contributors, k, normalize = FALSE)$max
  }
  pmax(count, contributors)
}

# Applies a kernel to a sdc_rast
spread <- function(x, passes, weighted = FALSE){
  assert_known_support(x)
  v <- cell_values(x)
  base <- base_scale(x)
  m <- lapply(v[value_layers(x)], function(l){
    l[is.na(l)] <- 0
    to_matrix(l, x$value)
  })
  n <- cell_contributors(x)
  n[is.na(n)] <- 0
  contributors <- kernel_contributors(countable(m$count, x), to_matrix(n, x$value), passes, weighted = weighted)

  for (k in passes){
    m$sum <- kernel_sum(m$sum, k)
    m$count <- kernel_sum(m$count, k)
    if (x$type == "numeric"){
      if (x$support == "cell"){
        l <- kernel_max(m$max, m$max2, k)
      } else {
        # a record is in several cells, so its contributions have to be added
        l <- bound_two(kernel_sum(m$max, k), kernel_sum(m$max2, k), m$sum)
      }
      m$max <- l$max
      m$max2 <- l$max2
    }
  }

  m$contributors <- contributors
  v <- as.data.frame(lapply(m, from_matrix))
  # out of reach of the kernel
  v[v$count <= 0, ] <- NA
  v$scale <- base
  x$value <- as_layers(v, x$value)
  x$support <- spread_support(x)
  x
}

# Smaller cells: the total of a cell is divided over its new cells
refine <- function(x, fact){
  assert_known_support(x)
  r <- terra::disagg(terra::rast(x$value, nlyrs = 1), fact = fact)
  base <- base_scale(x)
  if (x$support == "cell"){
    # removed cells stay out of the result
    x$data <- records_in_use(x)
  }
  x$data <- data.table::copy(x$data)
  cell <- terra::cellFromXY(r, as.matrix(x$data[, c("x", "y")]))
  data.table::set(x$data, j = "cell", value = cell)
  data.table::setkeyv(x$data, "cell")

  if (x$support == "cell"){
    v <- cell_values_from_points(x$data, r)
  } else {
    parent <- terra::cellFromXY(x$value, terra::xyFromCell(r, seq_len(terra::ncell(r))))
    v <- cell_values(x)[parent, value_layers(x)] / fact^2
    v$contributors <- cell_contributors(x)[parent]
  }
  v$scale <- base / fact^2

  x$value <- as_layers(v, r)
  x
}
