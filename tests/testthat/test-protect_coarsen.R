test_that("aggregate keeps the largest contributions", {
  a <- aggregate(small_raster(), fact = 2)
  expect_equal(a$value$sum[], 118)
  expect_equal(a$value$count[], 6)
  expect_equal(a$value$max[], 99)
  expect_equal(a$value$max2[], 8)
})

test_that("max2 can come from the same cell as max", {
  d <- data.frame(x = c(.5, .5, 1.5), y = c(.5, .5, 1.5))
  a <- aggregate(legacy_raster(d, c(10, 9, 3), r = small_grid()), fact = 2)
  expect_equal(a$value$max2[], 9)
})

test_that("protect_coarsen works after protect_quadtree", {
  x <- protect_quadtree(small_raster())
  expect_equal(raster::ncell(protect_coarsen(x)$value), 1)
})

test_that("aggregate works for sdc_rast", {
  x <- small_rast()
  a <- aggregate(x, fact = 2)
  expect_equal(rast_values(a), data.frame(sum = 118, count = 6, mean = 118/6, max = 99, max2 = 8, scale = 1))
  expect_equal(a$data$cell, rep(1, 6))
  expect_equal(protect_coarsen(x, fact = 2)$data, a$data)
  # x itself is not changed
  expect_equal(x$data$cell, c(2, 3, 3, 3, 4, 4))
})

test_that("aggregate of sdc_rast equals a coarser raster", {
  a <- aggregate(random_rast(), fact = 3)
  d <- a$data
  b <- sdc_rast(d[, c("x", "y")], d$value, r = a$value)
  expect_equal(rast_values(a), rast_values(b))
})
