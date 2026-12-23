test_that("kernels sum to 1 and use the resolution", {
  k <- gauss_kernel(2, c(1, 2))
  expect_equal(vapply(k, function(k) sum(k$w), 1), c(1, 1))
  expect_equal(max(k[[1]]$col), 6)
  expect_equal(max(k[[2]]$row), 3)
  expect_equal(nrow(circle_kernel(1, c(1, 1))[[1]]), 5)
})

test_that("shift_matrix moves values", {
  m <- matrix(1:4, 2)
  expect_equal(shift_matrix(m, 1, 0), rbind(0, c(1, 3)))
  expect_equal(shift_matrix(m, 0, -1), cbind(c(3, 4), 0))
  expect_equal(shift_matrix(m, 5, 0), matrix(0, 2, 2))
})

test_that("the C++ code gives the same results as the R code", {
  set.seed(1)
  random <- function(nr, nc) matrix(rexp(nr * nc) * (runif(nr * nc) < 0.4), nr, nc)
  # also one row or column, and a kernel larger than the raster
  for (d in list(c(13, 9), c(1, 12), c(12, 1), c(3, 2), c(1, 1))){
    m <- random(d[1], d[2])
    m2 <- m * runif(length(m))
    passes <- c(gauss_kernel(c(1, 1.7), c(1, 1)), circle_kernel(2.5, c(1, 2)))
    for (k in passes){
      for (normalize in c(TRUE, FALSE)){
        expect_equal(kernel_sum(m, k, normalize), kernel_sum_r(m, k, normalize))
        expect_equal(kernel_max(m, m2, k, normalize), kernel_max_r(m, m2, k, normalize))
      }
    }
  }
})

testthat::skip_on_cran()

test_that("the C++ code does not change its input", {
  m <- matrix(c(1, 0, 2, 5), 2)
  before <- m + 0
  k <- gauss_kernel(1, c(1, 1))[[1]]
  kernel_sum(m, k)
  kernel_max(m, m, k)
  expect_equal(m, before)
})
