test_that("max2 returns the second largest value", {
  expect_equal(max2(c(3, 1, 2)), 2)
  expect_equal(max2(c(3, 3)), 3)
  expect_equal(max2(3), 0)
})
