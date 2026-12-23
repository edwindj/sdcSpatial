quad_data <- function(){
  d <- expand.grid(
    x = c(0.20, 0.45, 0.70, 0.95),
    y = c(0.20, 0.45, 0.70, 0.95)
  )
  d$value <- c(1,1,2,2,
               1,1,2,2,
               3,3,4,4,
               3,3,4,4) + 0.2 * rep(c(1,-1), each = 4) * (-1 + 2*(seq_len(16) %% 2))
  d
}

test_that("protect_quadtree aggregates one zoom step", {
  d <- quad_data()
  x <- legacy_raster(d[,1:2], variable = d$value, r = 0.25, min_count = 2)
  qt <- protect_quadtree(x)

  expect_equal(
    qt$value$sum[],
    c(3, 3, 4, 4,
      3, 3, 4, 4,
      1, 1, 2, 2,
      1, 1, 2, 2)
  )
})

test_that("protect_quadtree aggregates until not sensitive", {
  d <- quad_data()
  x <- legacy_raster(d[,1:2], variable = d$value, r = 0.25, min_count = 5)
  expect_equal(protect_quadtree(x)$value$sum[], rep(2.5, 16))
  expect_equal(protect_quadtree(x, max_zoom = 1)$value$count[], rep(1, 16))
})

test_that("only the block with a sensitive cell is aggregated (issue #14)", {
  d <- quad_data()
  d <- head(rbind(d, d), -1)
  x <- legacy_raster(d[,1:2], variable = d$value, r = 0.25, min_count = 2)
  expect_equal(which(is_sensitive(x)[] == 1), 4)

  qt <- protect_quadtree(x)
  expect_equal(which(qt$value$scale[] < 1), c(3, 4, 7, 8))
  expect_equal(sensitivity_score(qt), 0)
})

test_that("dominance is kept over multiple zoom steps", {
  d <- expand.grid(x = 1:4 - 0.5, y = 1:4 - 0.5)
  r <- raster::raster(raster::extent(0, 4, 0, 4), res = 1)
  x <- legacy_raster(d, c(1000, 20, rep(1, 14)), r = r, min_count = 1)
  qt <- protect_quadtree(x)

  expect_equal(disclosure_risk(qt)[], rep(1000/1034, 16))
  expect_equal(disclosure_risk(qt, "internal")[], rep(1000/1014, 16))
  expect_equal(sensitivity_score(qt), 1)
})

test_that("sdc_rast: dominance is kept over multiple zoom steps", {
  d <- expand.grid(x = 1:4 - 0.5, y = 1:4 - 0.5)
  x <- sdc_rast(d, c(1000, 20, rep(1, 14)), r = 1, min_count = 1)
  qt <- protect_quadtree(x)
  expect_equal(terra::values(disclosure_risk(qt))[, 1], rep(1000/1034, 16))
  expect_equal(terra::values(disclosure_risk(qt, "internal"))[, 1], rep(1000/1014, 16))
  expect_equal(rast_values(qt)$zoom, rep(2, 16))

  # in two steps gives the same result
  qt2 <- x |> protect_quadtree(max_zoom = 1) |> protect_quadtree()
  expect_equal(rast_values(qt2), rast_values(qt))
})

skip_on_cran()

test_that("sdc_rast and sdc_raster have the same quadtree", {
  for (v in c("production", "fined")){
    a <- protect_quadtree(legacy_raster(enterprises, v, r = 500, min_count = 5, max_risk = 0.6))
    b <- protect_quadtree(sdc_rast(enterprises, v, r = 500, min_count = 5, max_risk = 0.6))
    layers <- c("sum", "count", "scale", if (v == "production") c("max", "max2"))
    a <- as.data.frame(raster::values(a$value))[layers]
    b <- rast_values(b)[layers]
    # the scale of an empty cell has no meaning
    a$scale[is.na(a$sum)] <- NA
    b$scale[is.na(b$sum)] <- NA
    expect_equal(b, a)
  }
})

test_that("sdc_rast: totals are preserved and settings are used", {
  x <- random_rast()
  qt <- protect_quadtree(x, min_count = 8)
  expect_equal(sum(rast_values(qt)$sum, na.rm = TRUE), sum(x$data$value))
  expect_equal(sum(rast_values(qt)$count, na.rm = TRUE), nrow(x$data))
  # a higher min_count needs larger blocks
  expect_gt(mean(rast_values(qt)$zoom), mean(rast_values(protect_quadtree(x, min_count = 1))$zoom))
})

test_that("sdc_rast: quadtree after smoothing does not understate the contributions", {
  for (seed in 1:5){
    x <- random_rast(seed, max_risk = 0.3)
    s <- protect_smooth(x, bw = 1)
    q <- protect_quadtree(s)
    v <- rast_values(q)
    expect_true(any(v$zoom > 0))

    # apply smoothing and the same blocks to each record
    true <- contributions(x, function(l){
      l <- apply_passes(l, x$value, gauss_kernel(1, c(1, 1)))
      out <- l
      for (z in setdiff(unique(v$zoom), 0)){
        b <- quad_block(7, 8, 2^z)
        i <- v$zoom == z
        out[i] <- ave(l, b)[i]
      }
      out
    })
    expect_equal(rowSums(true), v$sum)
    expect_true(all(v$max >= largest(true, 1) - 1e-9))
    expect_true(all(v$max2 >= largest(true, 2) - 1e-9))
    expect_true(all(v$contributors <= rowSums(true > 0) + 1e-9))
  }
})
