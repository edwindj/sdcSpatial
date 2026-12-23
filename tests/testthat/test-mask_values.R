test_that("masked_values adds the mean of the cell", {
  x <- masked_values(small_points(), small_raster())
  expect_equal(x$masked_values, c(5, 13/3, 13/3, 13/3, 50, 50))
})

test_that("masked_values works for sdc_rast", {
  x <- masked_values(small_points(), small_rast())
  expect_equal(x$masked_values, c(5, 13/3, 13/3, 13/3, 50, 50))
})
