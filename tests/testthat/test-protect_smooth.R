test_that("protect_smooth recalculates the mean and lowers the sensitivity", {
  x <- legacy_raster(enterprises, "production", r = 500, min_count = 5)
  p <- protect_smooth(x, bw = 1000)
  expect_equal(p$value$mean[], (p$value$sum / p$value$count)[])
  expect_lt(sensitivity_score(p), sensitivity_score(x))
})

test_that("sdc_rast: contributions are exact and totals are preserved", {
  x <- random_rast()
  p <- protect_smooth(x, bw = c(1, 1.5))
  v <- rast_values(p)

  k <- gauss_kernel(c(1, 1.5), c(1, 1))
  true <- contributions(x, function(l) apply_passes(l, x$value, k))
  expect_equal(v$sum, rowSums(true))
  expect_equal(v$max, largest(true, 1))
  # the second largest value per cell and per record are the same
  expect_equal(v$max2, largest(true, 2))
  expect_equal(sum(v$sum), sum(x$data$value))
  expect_equal(sum(v$count), nrow(x$data))
  expect_equal(v$scale, rep(1, nrow(v)))
})

test_that("sdc_rast: smoothing twice does not understate the contributions", {
  x <- random_rast()
  p <- x |> protect_smooth(bw = 1) |> protect_smooth(bw = 1)
  v <- rast_values(p)
  k <- gauss_kernel(1, c(1, 1))
  true <- contributions(x, function(l) apply_passes(l, x$value, c(k, k)))
  expect_equal(v$sum, rowSums(true))
  expect_true(all(v$max >= largest(true, 1) - 1e-9))
  expect_true(all(v$max2 >= largest(true, 2) - 1e-9))
})

# number of records with a positive contribution, or their total weight relative to the center
true_contributors <- function(x, passes, weighted = FALSE){
  cell <- terra::rowColFromCell(x$value, x$data$cell)
  target <- terra::rowColFromCell(x$value, seq_len(terra::ncell(x$value)))
  weight <- function(k, offset, column){
    w <- if (weighted) k$w / max(k$w) else rep(1, nrow(k))
    w <- w[match(offset, k[[column]])]
    ifelse(is.na(w), 0, w)
  }
  apply(target, 1, function(t){
    sum(weight(passes[[1]], t[2] - cell[, 2], "col") * weight(passes[[2]], t[1] - cell[, 1], "row"))
  })
}

test_that("sdc_rast: min_count is compared with the number of contributing records", {
  # a small bandwidth, so the kernel does not cover the whole raster
  x <- random_rast(n = 15, max_risk = 1)
  k <- gauss_kernel(1, c(1, 1))
  for (weighted in c(FALSE, TRUE)){
    p <- protect_smooth(x, bw = 1, weighted = weighted)
    n <- true_contributors(x, k, weighted)
    v <- rast_values(p)
    filled <- !is.na(v$sum)
    expect_equal(v$contributors[filled], n[filled])
    # a threshold between the values, so there are cells on both sides
    p$min_count <- mean(range(n[filled]))
    expect_equal(as.logical(terra::values(is_sensitive(p)))[filled], (n < p$min_count)[filled])
  }
})

test_that("sdc_rast: the number of contributors is not overstated when smoothing twice", {
  x <- random_rast(n = 15)
  p <- x |> protect_smooth(bw = 1) |> protect_smooth(bw = 1)
  k <- gauss_kernel(1, c(1, 1))
  true <- contributions(x, function(l) apply_passes(as.numeric(l > 0), x$value, c(k, k)))
  v <- rast_values(p)
  expect_true(all(v$contributors <= rowSums(true > 0) + 1e-9))
  expect_true(all(v$contributors >= v$count - 1e-9))
})

test_that("sdc_rast: a finer result has the same total", {
  x <- random_rast()
  p <- protect_smooth(x, bw = 1, smooth_fact = 4, keep_resolution = FALSE)
  v <- rast_values(p)
  expect_equal(terra::res(p$value), c(0.25, 0.25))
  expect_equal(sum(v$sum), sum(x$data$value))
  expect_equal(unique(v$scale), 1/16)
  expect_equal(p$data$cell, terra::cellFromXY(p$value, as.matrix(p$data[, c("x", "y")])))
  # the contributors do not depend on the size of the cells
  expect_lte(max(v$contributors), nrow(x$data))
  a <- rast_values(aggregate(p, fact = 4))
  expect_equal(unique(a$scale), 1)
  expect_lte(max(a$contributors), nrow(x$data))
})

test_that("sdc_rast: smoothing after a quadtree resets the scale", {
  x <- random_rast()
  p <- x |> protect_quadtree() |> protect_smooth(bw = 1)
  v <- rast_values(p)
  expect_equal(unique(v$scale), 1)
  expect_equal(sum(v$sum), sum(x$data$value))
  expect_lte(max(v$contributors), nrow(x$data))
})

test_that("sdc_rast: a small bandwidth gives a warning", {
  x <- small_rast()
  expect_warning(p <- protect_smooth(x, bw = 0.5), "bandwidth")
  expect_equal(rast_values(p), rast_values(x))
})
