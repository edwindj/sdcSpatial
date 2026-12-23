test_that("is_sensitive uses max_risk and min_count", {
  x <- small_raster()
  expect_equal(as.logical(is_sensitive(x)[]), c(NA, TRUE, FALSE, TRUE))
  expect_equal(as.logical(is_sensitive(x, max_risk = 1)[]), c(NA, TRUE, FALSE, FALSE))
  expect_equal(as.logical(is_sensitive(x, min_count = 4)[]), c(NA, TRUE, TRUE, TRUE))
})

test_that("is_sensitive works for sdc_rast", {
  x <- small_rast()
  s <- function(...) as.logical(terra::values(is_sensitive(x, ...)))
  expect_equal(s(), c(NA, TRUE, FALSE, TRUE))
  expect_equal(s(max_risk = 1), c(NA, TRUE, FALSE, FALSE))
  expect_equal(s(min_count = 4), c(NA, TRUE, TRUE, TRUE))
  expect_equal(s(risk_type = "internal", max_risk = 0.85), c(NA, TRUE, TRUE, TRUE))
})

test_that("unprotected maps have the same sensitivity for both classes", {
  for (v in c("production", "fined")){
    a <- legacy_raster(enterprises, v, r = 500, min_count = 5, max_risk = 0.6)
    b <- sdc_rast(enterprises, v, r = 500, min_count = 5, max_risk = 0.6)
    expect_equal(as.logical(terra::values(is_sensitive(b))), as.logical(is_sensitive(a)[]))
    expect_equal(sensitivity_score(b), sensitivity_score(a))
  }
})
