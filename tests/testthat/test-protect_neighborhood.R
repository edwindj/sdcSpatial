test_that("protect_neighborhood spreads values and recalculates the mean", {
  x <- legacy_raster(enterprises, "production", r = 500, min_count = 5)
  p <- protect_neighborhood(x, radius = 1000)
  expect_equal(p$value$mean[], (p$value$sum / p$value$count)[])
  expect_lt(max(p$value$sum[], na.rm = TRUE), max(x$value$sum[], na.rm = TRUE))
})

test_that("sdc_rast: protect_neighborhood is exact and preserves the total", {
  x <- random_rast()
  v <- rast_values(protect_neighborhood(x, radius = 2))
  true <- contributions(x, function(l) apply_passes(l, x$value, circle_kernel(2, c(1, 1))))
  expect_equal(v$sum, rowSums(true))
  expect_equal(v$max, largest(true, 1))
  expect_equal(v$max2, largest(true, 2))
  expect_equal(sum(v$sum), sum(x$data$value))
  expect_equal(v$contributors, rowSums(true > 0))
})
