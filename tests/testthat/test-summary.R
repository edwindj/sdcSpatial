test_that("summary shows sum and count", {
  s <- summary(small_raster())
  expect_equal(colnames(s$summary), c("sum", "count"))
  expect_equal(s$sensitivity_score, 2/3)
  expect_output(print(s), "sensitivity score")
})

test_that("summary works for sdc_rast", {
  s <- summary(small_rast())
  expect_equal(s$summary["Max.", ], c(sum = 100, count = 3))
  expect_equal(s$summary["NA's", ], c(sum = 1, count = 1))
  expect_output(print(s), "sensitivity score")
})
