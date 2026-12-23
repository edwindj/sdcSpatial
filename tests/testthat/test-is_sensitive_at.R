test_that("is_sensitive_at returns the sensitivity per point", {
  s <- is_sensitive_at(small_raster(), small_points())
  expect_equal(s, c(TRUE, FALSE, FALSE, FALSE, TRUE, TRUE))
})

test_that("is_sensitive_at works for sdc_rast", {
  x <- small_rast()
  p <- small_points()
  expected <- c(TRUE, FALSE, FALSE, FALSE, TRUE, TRUE)
  expect_equal(is_sensitive_at(x, p), expected)
  expect_equal(is_sensitive_at(x, terra::vect(p, geom = c("x", "y"))), expected)
  # outside of the raster
  expect_equal(is_sensitive_at(x, p + 10), rep(NA, 6))
})
