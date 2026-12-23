test_that("mask_voronoi moves points halfway to a neighbor", {
  skip_if_not_installed("FNN")
  x <- cbind(x = c(0, 2, 10), y = 0)
  expect_equal(mask_voronoi(x)[, 1], c(1, 1, 6))
  expect_equal(mask_voronoi(x, r = 5)[, 1], c(5, 6, 6))
})
