test_that("mask_random stays within distance r", {
  set.seed(1)
  x <- matrix(0, nrow = 100, ncol = 2)
  expect_lte(max(sqrt(rowSums(mask_random(x, r = 2)^2))), 2)
  r <- rep(c(1, 3), 50)
  expect_true(all(sqrt(rowSums(mask_random(x, r = r)^2)) <= r))
})
