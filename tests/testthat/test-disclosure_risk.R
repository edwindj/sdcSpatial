test_that("disclosure_risk is calculated per risk type", {
  x <- small_raster()
  expect_equal(disclosure_risk(x)[], c(NA, 1, 8/13, 0.99))
  expect_equal(disclosure_risk(x, "internal")[], c(NA, 1, 8/9, 1))
})

test_that("a logical variable always has a discrete risk", {
  x <- legacy_raster(small_points(), c(TRUE, FALSE, TRUE, TRUE, FALSE, TRUE), r = small_grid())
  expect_message(r <- disclosure_risk(x, "external"), "discrete")
  expect_equal(r[], c(NA, 1, 2/3, 0.5))
})

test_that("sdc_rast has the same risk as sdc_raster", {
  a <- legacy_raster(enterprises, "production", r = 500)
  b <- sdc_rast(enterprises, "production", r = 500)
  for (type in c("external", "internal")){
    expect_equal(
      terra::values(disclosure_risk(b, type))[, 1],
      disclosure_risk(a, type)[]
    )
  }
})

test_that("a cell with only zeros has risk 1", {
  x <- sdc_rast(small_points(), c(5, 0, 0, 0, 99, 1), r = small_grid())
  expect_equal(terra::values(disclosure_risk(x))[3], 1)
  expect_equal(terra::values(disclosure_risk(x, "internal"))[3], 1)
})
