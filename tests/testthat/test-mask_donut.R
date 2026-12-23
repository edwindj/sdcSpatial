test_that("mask_donut stays between r_min and r_max", {
  set.seed(1)
  d <- sqrt(rowSums(mask_donut(matrix(0, nrow = 100, ncol = 2), r_min = 1, r_max = 2)^2))
  expect_true(all(d >= 1 & d <= 2))
})
