test_that("remove_sensitive removes sensitive cells from all value layers", {
  x <- remove_sensitive(small_raster())
  for (n in c("sum", "count", "mean", "max", "max2")){
    expect_equal(which(!is.na(x$value[[n]][])), 3)
  }
  expect_equal(sensitivity_score(x), 0)
})

test_that("mask_sensitive is a synonym, and settings are stored", {
  x <- mask_sensitive(small_raster(), min_count = 4)
  expect_equal(x$min_count, 4)
  expect_true(all(is.na(x$value$sum[])))
})

test_that("remove_sensitive works for sdc_rast", {
  x <- small_rast()
  y <- remove_sensitive(x)
  expect_equal(rast_values(y)$sum, c(NA, NA, 13, NA))
  expect_equal(sensitivity_score(y), 0)
  expect_equal(mask_sensitive(x, min_count = 4)$min_count, 4)
  # x itself is not changed
  expect_equal(rast_values(x)$sum, c(NA, 5, 13, 100))
})

test_that("removed records do not come back in a next step", {
  y <- remove_sensitive(small_rast())
  y$max_risk <- 0.5
  expect_equal(rast_values(aggregate(y))$sum, 13)
  expect_equal(rast_values(aggregate(y))$max, 8)

  q <- rast_values(protect_quadtree(y))
  expect_equal(q$sum, rep(13/4, 4))
  expect_equal(q$max, rep(8/4, 4))

  s <- protect_smooth(y, bw = 1, smooth_fact = 2, keep_resolution = FALSE)
  expect_equal(sum(rast_values(s)$sum), 13)
})
