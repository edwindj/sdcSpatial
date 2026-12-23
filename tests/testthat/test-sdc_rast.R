layers <- function(x) terra::values(x$value)

test_that("sdc_rast calculates the layers", {
  v <- as.data.frame(layers(small_rast()))
  expect_named(v, c("sum", "count", "mean", "max", "max2", "scale"))
  expect_equal(v$sum, c(NA, 5, 13, 100))
  expect_equal(v$count, c(NA, 1, 3, 2))
  expect_equal(v$mean, c(NA, 5, 13/3, 50))
  expect_equal(v$max, c(NA, 5, 8, 99))
  expect_equal(v$max2, c(NA, 0, 4, 1))
})

test_that("the points are kept with their cell", {
  x <- small_rast()
  expect_s3_class(x$data, "data.table")
  expect_equal(data.table::key(x$data), "cell")
  expect_equal(x$data$cell, c(2, 3, 3, 3, 4, 4))
  expect_equal(x$data$value, c(5, 8, 4, 1, 99, 1))
})

test_that("the layers equal those of sdc_raster", {
  same <- function(x, variable, r){
    a <- legacy_raster(x, variable, r = r)
    b <- sdc_rast(x, variable, r = r)
    expect_equal(raster::values(a$value), layers(b), tolerance = 1e-9)
    expect_equal(raster::extent(a$value)[], as.vector(terra::ext(b$value)), ignore_attr = TRUE)
  }
  same(enterprises, "production", r = 500)
  same(enterprises, "fined", r = 200)
  same(dwellings[c("x", "y")], dwellings$consumption, r = 500)
  same(dwellings[c("x", "y")], dwellings$unemployed, r = 200)
})

test_that("all types of point data give the same result", {
  xy <- as.data.frame(sp::coordinates(enterprises))
  names(xy) <- c("a", "b")
  p <- enterprises$production
  expected <- layers(sdc_rast(enterprises, "production", r = 1000))

  expect_equal(layers(sdc_rast(xy, p, r = 1000)), expected)
  expect_equal(layers(sdc_rast(as.matrix(xy), p, r = 1000)), expected)
  expect_equal(layers(sdc_rast(cbind(xy, p = p), "p", r = 1000)), expected)
  expect_equal(layers(sdc_rast(terra::vect(enterprises), "production", r = 1000)), expected)
  # columns x and y go before position
  expect_equal(
    layers(sdc_rast(data.frame(p = p, x = xy$a, y = xy$b), "p", r = 1000)),
    expected
  )

  skip_if_not_installed("sf")
  x <- sdc_rast(sf::st_as_sf(enterprises), "production", r = 1000)
  expect_equal(layers(x), expected)
})

test_that("the crs is taken from the points or from the raster", {
  v <- terra::vect(small_points(), geom = c("x", "y"), crs = "EPSG:28992")
  x <- sdc_rast(v, 1:6, r = 1)
  expect_true(terra::same.crs(x$value, "EPSG:28992"))

  r <- terra::rast(small_grid())
  terra::crs(r) <- "EPSG:28992"
  expect_no_warning(x <- sdc_rast(small_points(), 1:6, r = r))
  expect_true(terra::same.crs(x$value, "EPSG:28992"))
  terra::crs(r) <- "EPSG:4326"
  expect_warning(sdc_rast(v, 1:6, r = r), "crs")
})

test_that("a raster object can be used for r, only its geometry is used", {
  r <- small_grid()
  r[] <- 1:4
  x <- sdc_rast(small_points(), c(5, 8, 4, 1, 99, 1), r = raster::brick(r, r))
  expect_equal(layers(x), layers(small_rast()))
})

test_that("missing values and points outside of the raster are removed", {
  d <- small_points()
  expect_message(x <- sdc_rast(d, c(5, NA, 4, 1, 99, 1), r = small_grid()), "1 record")
  expect_equal(layers(x)[3, c("sum", "count")], c(sum = 5, count = 2))

  d$x[1] <- 10
  expect_message(x <- sdc_rast(d, 1:6, r = small_grid()), "1 point")
  expect_equal(nrow(x$data), 5)
  expect_error(sdc_rast(d + 100, 1:6, r = small_grid()), "none of the points")
})

test_that("a logical variable has a discrete risk and no max", {
  x <- sdc_rast(small_points(), c(TRUE, FALSE, TRUE, TRUE, FALSE, TRUE), r = 1)
  expect_equal(x$type, "logical")
  expect_equal(x$risk_type, "discrete")
  expect_equal(names(x$value), c("sum", "count", "mean", "scale"))
})

test_that("sdc_rast checks its input", {
  d <- small_points()
  expect_error(sdc_rast(d, c(-1, 1:5), r = 1), "negative")
  expect_error(sdc_rast(d, c(Inf, 1:5), r = 1), "infinite")
  expect_error(sdc_rast(d, 1:5, r = 1), "each point")
  expect_error(sdc_rast(d, "z", r = 1), "not a column")
  expect_error(sdc_rast(d, rep(NA, 6), r = 1), "no points")
  expect_error(sdc_rast(cbind(d, z = "a"), "z", r = 1), "numeric or logical")
  expect_error(sdc_rast(d, 1:6, r = "a"), "raster")
  expect_error(sdc_rast(d, 1:6, r = 0), "positive")
  expect_error(sdc_rast(1:6, 1:6, r = 1), "data.frame")
  expect_error(assert_sdc_rast(small_raster()), "sdc_rast was expected")
})

test_that("the input is not changed", {
  d <- data.table::data.table(small_points(), z = 6:1)
  before <- data.table::copy(d)
  sdc_rast(d, "z", r = 1)
  expect_equal(d, before)
})

test_that("print warns for microdata", {
  expect_output(print(small_rast()), "6 original records \\(microdata\\)")
})
