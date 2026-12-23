test_that("hellinger_distance is between 0 and 1", {
  x <- matrix(1:4, 2)
  expect_equal(hellinger_distance(x, x), 0)
  expect_equal(hellinger_distance(x, 2 * x), 0)
  expect_equal(hellinger_distance(diag(2), 1 - diag(2)), 1)
  expect_gt(hellinger_distance(x, 2 * x, normalize = FALSE), 0)
  expect_error(hellinger_distance(x, matrix(1:6, 2)), "dimensions")
})
