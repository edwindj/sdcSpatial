test_that("release_rast returns only safe values", {
  r <- release_rast(small_rast())
  expect_s4_class(r, "SpatRaster")
  expect_equal(names(r), "mean")
  expect_equal(terra::values(r)[, 1], c(NA, NA, 13/3, NA))
  expect_equal(names(release_rast(small_rast(), c("sum", "count"))), c("sum", "count"))
  expect_true(all(is.na(terra::values(release_rast(small_rast(), min_count = 4)))))
})

test_that("release_rast does not release individual values", {
  expect_error(release_rast(small_rast(), "max"))
  expect_error(release_rast(small_raster()), "sdc_rast was expected")
})
