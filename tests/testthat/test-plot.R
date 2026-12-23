test_that("plot and plot_sensitive draw a map", {
  pdf(NULL)
  on.exit(dev.off())
  x <- small_raster()
  expect_no_error(plot(x))
  expect_no_error(plot(x, "sum", sensitive = FALSE))
  s <- plot_sensitive(x)
  expect_equal(as.logical(s[]), c(NA, TRUE, FALSE, TRUE))
})

test_that("plot and plot_sensitive work for sdc_rast", {
  pdf(NULL)
  on.exit(dev.off())
  x <- small_rast()
  expect_no_error(plot(x))
  expect_no_error(plot(x, "sum", sensitive = FALSE, main = "title"))
  s <- plot_sensitive(x)
  expect_equal(as.logical(terra::values(s)), c(NA, TRUE, FALSE, TRUE))
  # nothing is sensitive
  expect_no_error(plot(small_rast(min_count = 0, max_risk = 1)))
})
