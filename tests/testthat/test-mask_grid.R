test_that("mask_grid rounds down to the grid", {
  x <- cbind(x = c(2.5, 7.2), y = c(6.2, 4.4))
  expect_equal(mask_grid(x, r = 2), cbind(x = c(2, 6), y = c(6, 4)))
  expect_equal(mask_grid(x, r = small_grid()), floor(x))
  expect_error(mask_grid(x, r = "a"), "invalid input")
})

test_that("mask_grid accepts terra and sdc_rast objects", {
  x <- cbind(x = c(2.5, 7.2), y = c(6.2, 4.4))
  expect_equal(mask_grid(x, r = terra::rast(small_grid())), floor(x))
  expect_equal(mask_grid(x, r = small_rast()), floor(x))
})
