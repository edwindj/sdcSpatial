test_that("res works for a sdc_raster and a sdc_rast", {
  expect_equal(terra::res(small_raster()), c(1, 1))
  expect_equal(terra::res(small_rast()), c(1, 1))
})
