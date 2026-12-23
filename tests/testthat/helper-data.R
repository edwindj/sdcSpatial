# 2x2 grid, cell numbers:
#   1 (empty)    2: 5
#   3: 8, 4, 1   4: 99, 1
small_grid <- function(){
  raster::raster(raster::extent(0, 2, 0, 2), res = 1)
}

small_points <- function(){
  data.frame(
    x = c(1.5, 0.5, 0.4, 0.6, 1.5, 1.4),
    y = c(1.5, 0.5, 0.4, 0.6, 0.5, 0.4)
  )
}

# sdc_raster is deprecated, but still tested
legacy_raster <- function(...){
  suppressWarnings(sdc_raster(...), classes = "deprecatedWarning")
}

small_raster <- function(min_count = 2, ...){
  legacy_raster(
    small_points(),
    c(5, 8, 4, 1, 99, 1),
    r = small_grid(),
    min_count = min_count,
    ...
  )
}

# the same data, but as sdc_rast
small_rast <- function(min_count = 2, ...){
  sdc_rast(
    small_points(),
    c(5, 8, 4, 1, 99, 1),
    r = terra::rast(small_grid()),
    min_count = min_count,
    ...
  )
}

# random points on a 8x7 grid, with a few dominant values
random_rast <- function(seed = 1, n = 60, min_count = 3, ...){
  set.seed(seed)
  xy <- data.frame(x = runif(n, 0, 8), y = runif(n, 0, 7))
  r <- terra::rast(nrows = 7, ncols = 8, xmin = 0, xmax = 8, ymin = 0, ymax = 7, crs = "")
  sdc_rast(xy, rexp(n)^3, r = r, min_count = min_count, ...)
}

rast_values <- function(x) as.data.frame(terra::values(x$value))

# Contribution of each record to each cell, by applying a linear function f to the raster
# of each single record: matrix with a row per cell and a column per record.
contributions <- function(x, f){
  sapply(seq_len(nrow(x$data)), function(i){
    l <- numeric(terra::ncell(x$value))
    l[x$data$cell[i]] <- x$data$value[i]
    f(l)
  })
}

apply_passes <- function(l, r, passes){
  m <- to_matrix(l, r)
  for (k in passes){
    m <- kernel_sum(m, k)
  }
  from_matrix(m)
}

largest <- function(m, i) apply(m, 1, function(v) sort(v, decreasing = TRUE)[i])
