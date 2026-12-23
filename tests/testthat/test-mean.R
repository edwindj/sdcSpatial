test_that("mean and sum extract a layer", {
  x <- small_raster()
  expect_equal(mean(x)[], c(NA, 5, 13/3, 50))
  expect_equal(sum(x)[], c(NA, 5, 13, 100))
})

test_that("mean and sum work for sdc_rast", {
  x <- small_rast()
  expect_equal(terra::values(mean(x))[, 1], c(NA, 5, 13/3, 50))
  expect_equal(terra::values(sum(x))[, 1], c(NA, 5, 13, 100))
})
