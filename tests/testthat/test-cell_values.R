test_that("largest_two returns the two largest values per group", {
  l <- largest_two(c(3, 1, 3, 3, 4), c(1, 5, 7, 7, 2), n = 4)
  expect_equal(l$max, c(5, NA, 7, 2))
  expect_equal(l$max2, c(0, NA, 7, 0))

  set.seed(1)
  group <- sample(20, 200, replace = TRUE)
  value <- round(rexp(200), 1)
  expect_equal(largest_two(group, value, n = 25), largest_two_r(group, value, n = 25))
  expect_equal(largest_two(c(1, 1), c(NA, 3), n = 1), data.frame(max = 3, max2 = 0))
  expect_error(largest_two(3, 1, n = 2), "group")
})

test_that("group_sum adds per group", {
  expect_equal(group_sum(c(1, 2, NA, 4), c(1, 1, 2, 4), n = 4), c(3, 0, 0, 4))
  expect_error(group_sum(1, 0, n = 2), "group")
  expect_error(group_sum(1:2, 1, n = 2), "length")
})

test_that("to_matrix and from_matrix are each others inverse", {
  r <- terra::rast(nrows = 2, ncols = 3)
  expect_equal(to_matrix(1:6, r)[1, ], 1:3)
  expect_equal(from_matrix(to_matrix(1:6, r)), 1:6)
})
