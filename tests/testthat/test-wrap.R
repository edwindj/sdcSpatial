test_that("a wrapped sdc_rast survives saveRDS", {
  x <- small_rast()
  file <- tempfile(fileext = ".rds")
  on.exit(unlink(file))
  saveRDS(terra::wrap(x), file)
  y <- readRDS(file)
  expect_output(print(y), "microdata")

  y <- terra::unwrap(y)
  expect_s3_class(y, "sdc_rast")
  expect_equal(terra::values(y$value), terra::values(x$value))
  expect_equal(y$data, x$data)
  expect_equal(y$min_count, x$min_count)
})
