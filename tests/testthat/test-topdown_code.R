test_that("topdown_code clamps values", {
  r <- topdown_code(small_raster()$value$sum, top = 50, down = 10)
  expect_equal(r[], c(NA, 10, 13, 50))
})
