test_that("create_rast rounds the extent to the resolution", {
  xy <- data.frame(x = c(12, 38), y = c(5, 21))
  r <- create_rast(xy, res = 10)
  expect_equal(as.vector(terra::ext(r)), c(10, 40, 0, 30), ignore_attr = TRUE)
  expect_equal(terra::res(r), c(10, 10))
  expect_equal(terra::res(create_rast(xy, res = c(10, 5))), c(10, 5))
})

test_that("create_rast works for one point on a grid line", {
  r <- create_rast(data.frame(x = 200, y = 400), res = 200)
  expect_equal(terra::ncell(r), 1)
})
