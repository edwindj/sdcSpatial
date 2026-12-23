test_that("sensitivity_score is the fraction of filled cells", {
  x <- small_raster()
  expect_equal(sensitivity_score(x), 2/3)
  expect_equal(sensitivity_score(x, max_risk = 1), 1/3)
})

test_that("sensitivity_score works for sdc_rast", {
  x <- small_rast()
  expect_equal(sensitivity_score(x), 2/3)
  expect_equal(sensitivity_score(x, max_risk = 1), 1/3)
})
