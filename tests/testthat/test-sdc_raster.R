test_that("sdc_raster is deprecated, its methods are silent", {
  expect_warning(
    x <- sdc_raster(small_points(), c(5, 8, 4, 1, 99, 1), r = small_grid()),
    "sdc_rast",
    class = "deprecatedWarning"
  )
  expect_no_warning(is_sensitive(x))
  expect_no_warning(remove_sensitive(x), class = "deprecatedWarning")
})

test_that("sdc_raster calculates the layers", {
  x <- small_raster()
  v <- x$value
  expect_equal(v$sum[], c(NA, 5, 13, 100))
  expect_equal(v$count[], c(NA, 1, 3, 2))
  expect_equal(v$mean[], c(NA, 5, 13/3, 50))
  expect_equal(v$max[], c(NA, 5, 8, 99))
  expect_equal(v$max2[], c(NA, 0, 4, 1))
})

test_that("sdc_raster accepts sp, sf and data.frame input", {
  xy <- as.data.frame(sp::coordinates(enterprises))
  a <- legacy_raster(enterprises, "production", r = 1000)
  b <- legacy_raster(xy, enterprises$production, r = 1000)
  expect_equal(a$value[], b$value[])

  skip_if_not_installed("sf")
  s <- legacy_raster(sf::st_as_sf(enterprises), "production", r = 1000)
  expect_equal(a$value[], s$value[])
})

test_that("sdc_raster sets the risk type of a logical", {
  x <- legacy_raster(small_points(), c(TRUE, FALSE, TRUE, TRUE, FALSE, TRUE), r = 1)
  expect_equal(x$type, "logical")
  expect_equal(x$risk_type, "discrete")
})

test_that("sdc_raster checks its input", {
  expect_error(legacy_raster(small_points(), 1:6, r = "a"), "raster")
  d <- cbind(small_points(), name = letters[1:6])
  expect_error(legacy_raster(d, "name", r = 1), "numeric or logical")
  expect_error(sensitivity_score(list()))
})

test_that("results of sdc_raster are frozen", {
  expected <- read.csv(test_path("reference-sdc_raster.csv"))
  expect_equal(reference_table(), expected, tolerance = 1e-6)
})

test_that("print shows the settings", {
  expect_output(print(small_raster()), "min_count: 2")
})
