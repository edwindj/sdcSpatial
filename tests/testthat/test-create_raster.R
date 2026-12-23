test_that("create_raster rounds the extent to the resolution", {
  r <- create_raster(raster::extent(12, 38, 5, 21), res = 10)
  expect_equal(raster::extent(r)[], c(10, 40, 0, 30))
  expect_equal(raster::res(r), c(10, 10))
})
