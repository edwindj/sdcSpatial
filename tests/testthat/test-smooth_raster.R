test_that("smooth_raster keeps or refines the resolution", {
  r <- legacy_raster(enterprises, "production", r = 1000)$value
  expect_equal(raster::res(smooth_raster(r, bw = 1000)), c(1000, 1000))
  s <- smooth_raster(r, bw = 1000, smooth_fact = 4, keep_resolution = FALSE)
  expect_equal(raster::res(s), c(250, 250))
})

test_that("smooth_raster does nothing when the bandwidth is too small", {
  r <- small_raster()$value
  expect_warning(s <- smooth_raster(r, bw = 0.5), "bandwidth")
  expect_equal(s[], r[])
})

test_that("smooth_raster works for a SpatRaster", {
  r <- small_rast()$value[[c("sum", "count")]]
  s <- smooth_raster(r, bw = 1)
  expect_s4_class(s, "SpatRaster")
  expect_equal(colSums(terra::values(s)), c(sum = 118, count = 6))

  s <- smooth_raster(r, bw = 1, smooth_fact = 2, keep_resolution = FALSE, type = "circle")
  expect_equal(terra::res(s), c(0.5, 0.5))
  expect_equal(colSums(terra::values(s)), c(sum = 118, count = 6))
  expect_warning(smooth_raster(r, bw = 0.1), "bandwidth")
})
