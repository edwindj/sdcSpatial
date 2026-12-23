test_that("mask_weighted_random is limited by the k-th neighbor and by r", {
  skip_if_not_installed("FNN")
  set.seed(1)
  x <- cbind(x = c(0, 1, 10), y = 0)
  moved <- function(m) sqrt(rowSums((m - x)^2))
  expect_true(all(moved(mask_weighted_random(x, k = 1)) <= c(1, 1, 9)))
  expect_true(all(moved(mask_weighted_random(x, k = 1, r = 0.5)) <= 0.5))
})
