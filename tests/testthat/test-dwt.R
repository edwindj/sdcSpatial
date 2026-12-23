test_that("dwt2_inverse reconstructs the input of dwt2_forward", {
  set.seed(1)
  for (wavelet in c("haar", "db2", "db4", "la8")){
    for (d in list(c(64, 64), c(61, 83))){
      x <- matrix(rnorm(prod(d)), nrow = d[1])
      w <- dwt2_forward(x, J = 3, wavelet = wavelet)
      expect_equal(dwt2_inverse(w), x, tolerance = 1e-9)
    }
  }
})

test_that("dwt2_forward checks its input", {
  x <- matrix(1, nrow = 8, ncol = 8)
  expect_error(dwt2_forward(x, J = 1, wavelet = "unknown"), "Unknown wavelet")
  expect_error(dwt2_forward(x, J = 3, wavelet = "la8"), "too small")
})
