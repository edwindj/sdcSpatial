# sdc_rast with given counts per cell, and value 1 for each record
count_rast <- function(m, min_count, value = 1){
  cell <- rep(seq_along(m), as.vector(t(m)))
  r <- terra::rast(
    nrows = nrow(m), ncols = ncol(m),
    xmin = 0, xmax = ncol(m), ymin = 0, ymax = nrow(m), crs = ""
  )
  sdc_rast(as.data.frame(terra::xyFromCell(r, cell)), rep_len(value, length(cell)), r = r, min_count = min_count, max_risk = 1)
}
count_of <- function(x) to_matrix(rast_values(x)$count, x$value)

haar <- function(...) protect_wavelet(..., wf = "haar")

test_that("wavelet_support is the smallest side of each detail", {
  m <- rbind(
    c(1, 2),
    c(3, 4)
  )
  # total, x: 4 and 6, y: 3 and 7, diagonal: 5 and 5
  for (weighted in c(TRUE, FALSE)){
    expect_equal(wavelet_support(m, m, 0:1, 0:1, 1, "haar", 0.01, weighted), rbind(c(10, 4), c(3, 5)))
  }
})

test_that("wavelet_support uses the weights of the filter", {
  set.seed(1)
  count <- matrix(rpois(32 * 32, 1), 32, 32)
  one <- function(i){
    e <- matrix(0, 32, 32)
    e[i] <- 1
    e
  }
  for (wf in c("la8", "db2")){
    # weights of a coefficient: transform back
    for (i in c(1, 2 + 32 * 4, 6 + 32 * 5, 10 + 32 * 3, 20 + 32 * 25)){
      w <- dwt2_inverse(list(coefficients = one(i), nrow = 32, ncol = 32, prow = 32, pcol = 32, J = 3, wavelet = wf))
      r <- abs(w) / max(abs(w))
      use <- r >= 0.01
      side <- function(v) c(sum((v * count)[use & w > 0]), sum((v * count)[use & w < 0]))
      f <- if (i == 1) sum else min
      expect_equal(wavelet_support(count, count, 0:31, 0:31, 3, wf, 0.01, FALSE)[i], f(side(1)))
      expect_equal(wavelet_support(count, count, 0:31, 0:31, 3, wf, 0.01, TRUE)[i], f(side(r)), tolerance = 1e-6)
    }
  }
})

test_that("copies at the border do not count as extra records", {
  count <- matrix(1, 5, 5)
  for (wf in c("haar", "la8")){
    i <- extend_index(5, 2, wf)$index - 1L
    expect_lte(max(wavelet_support(count, count, i, i, 2, wf, 0.01, FALSE)), 25)
  }
})

testthat::skip_on_cran()

test_that("a 4x4 example is protected as calculated by hand", {
  m <- rbind(
    c(9, 9, 1, 1),
    c(9, 9, 1, 1),
    c(8, 0, 5, 5),
    c(8, 0, 5, 5)
  )
  p <- haar(
    count_rast(m, min_count = 5),
    depth = 2,
    coarsen = FALSE,
    clip = FALSE,
    empty_na = FALSE
  )
  # Upper left: all sides have 18 records, so not changed.
  # Upper right: all sides have 2 records, but the cells are equal, so no details to lose.
  # Lower left: left 16 and right 0, so without x and with y (8, 8), which is 0.
  # Lower right: not changed.
  # Second level: x 52 and 24, y 40 and 36, diagonal 56 and 20, so not changed.
  expect_equal(count_of(p), rbind(m[1:2, ], c(4, 4, 5, 5), c(4, 4, 5, 5)))
})

test_that("directions are judged separately", {
  m <- rbind(
    c(6, 1),
    c(6, 1)
  )
  # left 12 and right 2: x is removed. y 7 and 7, diagonal 7 and 7
  p <- haar(count_rast(m, min_count = 5), depth = 1)
  expect_equal(count_of(p), matrix(3.5, 2, 2))
  m <- rbind(
    c(6, 6),
    c(0, 9)
  )
  # x 6 and 15, y 12 and 9 are kept, diagonal 15 and 6 is kept as well for min_count 5
  expect_equal(count_of(haar(count_rast(m, 5), depth = 1, empty_na = FALSE)), m)
  # with min_count 7 only y is kept: 6 and 4.5
  expect_equal(count_of(haar(count_rast(m, 7), depth = 1)), rbind(c(6, 6), c(4.5, 4.5)))
})

test_that("cells that come back unchanged with too few records are sensitive", {
  m <- rbind(
    c(1, 9),
    c(9, 9)
  )
  x <- count_rast(m, min_count = 5)
  p <- haar(x, depth = 1, coarsen = FALSE)
  expect_equal(count_of(p), m)
  expect_equal(rast_values(p)$contributors, c(1, 9, 9, 9))
  expect_equal(as.logical(terra::values(is_sensitive(p))), c(TRUE, FALSE, FALSE, FALSE))
  expect_equal(terra::values(release_rast(p, "count"))[, 1], c(NA, 9, 9, 9))

  # by default the details of that block are removed
  p <- haar(x, depth = 1)
  expect_equal(count_of(p), matrix(7, 2, 2))
  expect_equal(sensitivity_score(p), 0)
})

test_that("remove_finest removes the finest details at a cell", {
  finest <- function(keep, row, col, ...) remove_finest(keep, row, col, 2, "haar", 0.25)
  keep <- matrix(1, 4, 4)
  # cell in the first row and last column: upper right block
  k <- finest(keep, 0, 3)
  expect_equal(which(k$keep == 0), sort(c(1 + 3 * 4, 3 + 1 * 4, 3 + 3 * 4)))
  expect_equal(which(k$touched == 1), c(9, 10, 13, 14))
  # next time the details of the next scale
  k <- finest(k$keep, 0, 3)
  expect_equal(k$keep[1:2, 1:2], rbind(c(1, 0), c(0, 0)))
  expect_true(all(k$touched == 1))
  expect_equal(finest(k$keep, 0, 3)$keep, k$keep)
  expect_equal(finest(keep, integer(), integer())$keep, keep)
})

test_that("with coarsen only blocks of the largest size are sensitive", {
  for (x in list(
    sdc_rast(enterprises, "production", r = 200, min_count = 3, max_risk = 0.6),
    sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 200)
  )){
    p <- haar(x, depth = 3, empty_na = FALSE)
    v <- rast_values(p)
    s <- terra::values(is_sensitive(p))[, 1] %in% 1
    block <- quad_block(terra::nrow(x$value), terra::ncol(x$value), 2^3)
    expect_true(any(s))
    expect_true(all(ave(s, block, FUN = function(l) length(unique(l))) == 1))
    range <- ave(v$count, block, FUN = function(l) diff(range(l)))
    expect_lt(max(range[s]), 1e-6)

    expect_lt(sensitivity_score(p), sensitivity_score(haar(x, depth = 3, coarsen = FALSE)))
    expect_equal(sum(v$sum), sum(x$data$value))
  }
})

test_that("the border has no influence", {
  # one block of 4x4 that is not sensitive: a larger depth makes no difference
  m <- matrix(rep(c(20, 30, 40, 50), each = 4), 4, 4)
  x <- count_rast(m, min_count = 5)
  for (depth in 1:5){
    expect_equal(count_of(haar(x, depth = depth)), m)
  }
  # also when the raster is not a multiple of 2
  m <- matrix(20 + 1:15, 3, 5)
  expect_equal(count_of(haar(count_rast(m, min_count = 5), depth = 4)), m)
})

test_that("a block with too few records stays sensitive", {
  m <- rbind(
    c(1, 0),
    c(0, 1)
  )
  p <- haar(count_rast(m, min_count = 5), depth = 1)
  expect_equal(count_of(p), matrix(0.5, 2, 2))
  expect_equal(sensitivity_score(p), 1)
})

test_that("the total is preserved, also when the size is not a multiple of the blocks", {
  for (depth in 1:4){
    for (clip in c(TRUE, FALSE)){
      x <- random_rast(n = 100, min_count = 4)
      v <- rast_values(haar(x, depth = depth, clip = clip))
      expect_equal(sum(v$count, na.rm = TRUE), 100)
      expect_equal(sum(v$sum, na.rm = TRUE), sum(x$data$value))
      if (clip){
        expect_true(all(v$sum >= 0 & v$count >= 0, na.rm = TRUE))
      }
    }
  }
})

test_that("the contributions are exact, also at the border", {
  set.seed(2)
  nr <- 5
  nc <- 6
  n <- matrix(rpois(nr * nc, 2) * (runif(nr * nc) < 0.8), nr, nc)
  m1 <- matrix(rexp(nr * nc), nr, nc) * (n > 0)
  m2 <- m1 * runif(nr * nc) * (n > 1)
  s <- m1 + m2
  for (wf in c("haar", "db2", "db4", "la8")){
    rows <- extend_index(nr, 2, wf)
    cols <- extend_index(nc, 2, wf)
    keep <- matrix(rbinom(length(rows$index) * length(cols$index), 1, 0.5), length(rows$index))
    # weight of each cell in the result, by filtering a raster with only that cell
    w <- sapply(seq_len(nr * nc), function(i){
      e <- matrix(0, nr, nc)
      e[i] <- 1
      m <- wavelet_filter(e[rows$index, cols$index], keep, 2, wf)
      as.vector(m[rows$raster, cols$raster])
    })
    # only positive weights
    w[w < 1e-8] <- 0

    for (min_weight in c(0, 0.05)){
      for (weighted in c(TRUE, FALSE)){
        l <- wavelet_contributions(
          s, n, n, n, m1, m2, keep, rows$index - 1L, cols$index - 1L, rows$raster[1] - 1L, cols$raster[1] - 1L,
          seq_len(nr * nc) - 1L, 2, wf, min_weight, weighted
        )
        k <- w[, n > 0]
        k <- k / pmax(apply(k, 1, max), 1e-8)
        k[k < min_weight] <- 0
        relative <- if (weighted) k else (k > 0) * 1
        expect_equal(as.vector(l$contributors), as.vector(relative %*% n[n > 0]), tolerance = 1e-6)
        expect_equal(as.vector(l$sum), as.vector(w %*% as.vector(s)), tolerance = 1e-6)
        expect_equal(as.vector(l$count), as.vector(w %*% as.vector(n)), tolerance = 1e-6)
        each <- cbind(sweep(w, 2, as.vector(m1), "*"), sweep(w, 2, as.vector(m2), "*"))
        expect_equal(as.vector(l$max), largest(each, 1), tolerance = 1e-6)
        expect_equal(as.vector(l$max2), largest(each, 2), tolerance = 1e-6)
      }
    }
  }
})

test_that("extend_index copies cells within the raster", {
  index <- function(n, depth) extend_index(n, depth, "haar")$index
  expect_equal(index(4, 2), 1:4)
  expect_equal(index(3, 2), c(1, 2, 3, 3))
  expect_equal(index(5, 3), c(1:5, 5, 5, 5))
  expect_equal(index(6, 3), c(1:6, 5, 6))
  expect_equal(index(1, 2), rep(1, 4))

  i <- extend_index(5, 1, "la8")
  expect_equal(i$index[i$raster], 1:5)
  expect_equal(i$index[i$raster[1] - 1:6], c(1:5, 5))
  expect_equal(i$index[i$raster[5] + 1:6], c(5:1, 1))
  expect_equal(length(i$index) %% 2, 0)
})

test_that("a map with enough records does not change, for each wavelet and depth", {
  m <- matrix(100 + rpois(5 * 7, 20), 5, 7)
  for (wf in c("haar", "db2", "db4", "la8")){
    for (depth in 1:4){
      expect_equal(count_of(protect_wavelet(count_rast(m, min_count = 5), wf = wf, depth = depth)), m)
    }
  }
})

test_that("la8: totals are preserved, and the remaining cells are safe", {
  x <- sdc_rast(enterprises, "production", r = 500, min_count = 5, max_risk = 0.8)
  p <- protect_wavelet(x, wf = "la8", depth = 3)
  v <- rast_values(p)
  expect_equal(sum(v$sum, na.rm = TRUE), sum(x$data$value))
  expect_equal(sum(v$count, na.rm = TRUE), nrow(x$data))
  expect_lt(sensitivity_score(p), sensitivity_score(protect_wavelet(x, wf = "la8", depth = 3, coarsen = FALSE)))
  safe <- terra::values(is_sensitive(p))[, 1] %in% 0
  expect_true(all(v$contributors[safe] >= 5 & v$max[safe] <= 0.8 * v$sum[safe] + 1e-6))
})

test_that("updating only the cells that changed gives the same as all cells", {
  x <- random_rast(n = 80, min_count = 6)
  p <- protect_wavelet(x, wf = "db2", depth = 2)
  # the contributors do not depend on the values
  q <- x
  q$max_risk <- 1
  expect_equal(p$data, protect_wavelet(q, wf = "db2", depth = 2)$data)
  v <- rast_values(p)
  expect_true(all(v$max >= v$max2, na.rm = TRUE))
})

test_that("without check only the details and the largest scale are judged", {
  x <- sdc_rast(enterprises, "production", r = 500, min_count = 5)
  for (wf in c("haar", "la8")){
    p <- protect_wavelet(x, wf = wf, depth = 2, check = FALSE)
    q <- protect_wavelet(x, wf = wf, depth = 2, coarsen = FALSE, min_weight = 0.3)
    expect_equal(rast_values(p)$sum, rast_values(q)$sum)
    expect_null(rast_values(p)$max)
    expect_lt(sensitivity_score(p), sensitivity_score(q))
  }
  # most unsafe cells should not come back unchanged
  x <- sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 200)
  unsafe <- terra::values(is_sensitive(x))[, 1] %in% 1
  count <- rast_values(x)$count
  for (wf in c("haar", "db2", "db4", "la8")){
    v <- rast_values(protect_wavelet(x, wf = wf, check = FALSE))
    same <- abs(v$count - count) < 0.05 * count
    expect_lt(mean(same[unsafe], na.rm = TRUE), 0.15)
  }

  # blocks with too few records are sensitive
  p <- protect_wavelet(count_rast(diag(2), min_count = 5), wf = "haar", depth = 1, check = FALSE)
  expect_equal(sensitivity_score(p), 1)
})

test_that("empty cells are NA or zero, a zero sum stays", {
  m <- cbind(matrix(6, 4, 4), matrix(0, 4, 4))
  x <- count_rast(m, min_count = 5, value = 0)
  v <- rast_values(haar(x, depth = 2))
  empty <- as.vector(t(m)) == 0
  expect_equal(is.na(v$sum), empty)
  expect_equal(v$sum[!empty], rep(0, 16))

  p <- haar(x, depth = 2, empty_na = FALSE)
  v <- rast_values(p)
  expect_equal(v$count[empty], rep(0, 16))
  expect_true(all(is.na(v$mean[empty])))
  # an empty block discloses nothing
  expect_true(all(is.na(terra::values(is_sensitive(p))[empty])))
})

test_that("a fraction is between 0 and 1", {
  x <- sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 200)
  for (wf in c("la8", "haar")){
    p <- protect_wavelet(x, wf = wf)
    m <- terra::values(mean(p))
    expect_true(all(m >= 0 & m <= 1, na.rm = TRUE))
    expect_lt(sensitivity_score(p), sensitivity_score(x))
  }
  # Haar: a cell that did not change and had too few records is sensitive. With la8 a cell can by chance have
  # its original count, while it is determined by many other records.
  same <- which(abs(rast_values(p)$count - rast_values(x)$count) < 1e-3 & rast_values(x)$count < 10)
  expect_true(all(terra::values(is_sensitive(p))[same] == 1))
})

test_that("the mean has no extreme values", {
  for (x in list(
    sdc_rast(dwellings[c("x", "y")], dwellings$consumption, r = 200),
    sdc_rast(enterprises, "production", r = 200, min_count = 3)
  )){
    range <- range(rast_values(x)$mean, na.rm = TRUE)
    for (wf in c("haar", "db2", "db4", "la8")){
      for (check in c(TRUE, FALSE)){
        v <- rast_values(protect_wavelet(x, wf = wf, check = check))
        # one factor for the whole map restores the total
        expect_lt(max(v$mean, na.rm = TRUE), 1.1 * range[2])
        expect_gt(min(v$mean, na.rm = TRUE), 0.9 * range[1])
        expect_equal(sum(v$sum, na.rm = TRUE), sum(x$data$value))
      }
    }
  }
})

test_that("haar: cells with enough records stay on the map", {
  for (x in list(
    sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 200),
    sdc_rast(enterprises, "production", r = 200, min_count = 3)
  )){
    filled <- rast_values(x)$count %in% x$min_count:1e6
    for (clip in c(TRUE, FALSE)){
      expect_true(all(rast_values(haar(x, clip = clip))$count[filled] > 0))
    }
    # without coarsen some have a count of zero
    expect_true(anyNA(rast_values(haar(x, coarsen = FALSE))$count[filled]))
  }
})

test_that("empty_na only changes how empty cells are shown", {
  for (x in list(
    sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 200),
    sdc_rast(enterprises, "production", r = 200, min_count = 3)
  )){
    for (wf in c("haar", "la8")){
      p <- protect_wavelet(x, wf = wf)
      q <- protect_wavelet(x, wf = wf, empty_na = FALSE)
      v <- rast_values(q)
      v[v$count == 0, names(v) != "scale"] <- NA
      expect_equal(rast_values(p), v)
      expect_equal(sensitivity_score(p), sensitivity_score(q))
    }
  }
})

test_that("cap_sum limits the sum and keeps the total", {
  expect_equal(cap_sum(c(1.5, 1, 0), c(1, 4, 2)), c(1, 1.5, 0))
  expect_equal(cap_sum(c(1, 2), c(3, 3)), c(1, 2))
  # not possible: there are no other cells with a sum
  expect_equal(cap_sum(c(2, 0), c(1, 5)), c(1, 0))
})

test_that("a constant value stays constant", {
  set.seed(3)
  m <- matrix(rpois(12 * 10, 3) * (runif(120) < 0.6), 12, 10)
  x <- count_rast(m, min_count = 5, value = 7)
  for (wf in c("haar", "db2", "db4", "la8")){
    v <- rast_values(protect_wavelet(x, wf = wf, depth = 2))
    expect_equal(v$mean[!is.na(v$mean)], rep(7, sum(!is.na(v$mean))))
  }
})

test_that("protect_wavelet checks its input", {
  x <- random_rast()
  expect_error(protect_wavelet(small_raster()), "sdc_rast")
  expect_error(protect_wavelet(x, wf = "unknown"))
  expect_error(protect_wavelet(x, depth = 0), "depth")
  for (p in list(protect_wavelet(x, check = FALSE), protect_wavelet(x, clip = FALSE))){
    expect_error(protect_smooth(p, bw = 1), "check = TRUE")
    expect_error(protect_smooth(p, bw = 1, keep_resolution = FALSE), "check = TRUE")
    expect_error(protect_quadtree(p), "check = TRUE")
    expect_error(protect_wavelet(p), "check = TRUE")
    expect_error(aggregate(p), "check = TRUE")
  }
})

# Exact contribution of the records to each cell after protection f, which has to be linear in the values: the
# risk is not used. A wavelet rescales the total, which has a different factor for each cell of origin. These
# factors follow from the result for all records.
chain_contributions <- function(x, f){
  cells <- unique(x$data$cell)
  one <- sapply(cells, function(cell){
    d <- x
    d$data <- data.table::copy(x$data)
    data.table::set(d$data, j = "value", value = as.numeric(d$data$cell == cell))
    v <- cell_values_from_points(d$data, d$value)
    v$scale <- 1
    d$value <- as_layers(v, d$value)
    s <- rast_values(f(d))$sum
    ifelse(is.na(s), 0, s) / sum(x$data$cell == cell)
  })
  total <- tapply(x$data$value, factor(x$data$cell, cells), sum)
  all <- rast_values(f(x))$sum
  all[is.na(all)] <- 0
  # cells with the same weights have the same factor
  group <- match(data.frame(signif(one, 8)), data.frame(signif(one, 8)))
  use <- unique(group)
  total <- tapply(total, factor(group, use), sum)
  factor <- qr.solve(sweep(one[, use], 2, total, "*"), all, tol = 1e-12)
  # a column per record
  i <- match(x$data$cell, cells)
  weight <- sweep(one[, i], 2, factor[match(group[i], use)], "*")
  expect_equal(as.vector(weight %*% x$data$value), all)
  weight
}

test_that("combining methods does not understate the risk", {
  wavelet <- function(x, ...) protect_wavelet(x, depth = 1, ...)
  smooth <- function(x) protect_smooth(x, bw = 1)
  chains <- list(
    function(x) smooth(wavelet(x)),
    function(x) wavelet(smooth(x)),
    function(x) wavelet(protect_quadtree(x, max_zoom = 1)),
    function(x) protect_quadtree(wavelet(x, coarsen = FALSE)),
    function(x) wavelet(wavelet(x)),
    function(x) smooth(smooth(wavelet(x))),
    function(x) smooth(protect_quadtree(wavelet(x, coarsen = FALSE))),
    function(x) protect_neighborhood(wavelet(x), radius = 2),
    function(x) wavelet(smooth(wavelet(x, wf = "haar")), wf = "haar"),
    function(x) wavelet(smooth(x), wf = "db2", weighted = TRUE)
  )
  # maps for which the factors in chain_contributions can be solved
  for (seed in 2:4){
    x <- random_rast(seed, n = 25, max_risk = 1)
    for (f in chains){
      weight <- chain_contributions(x, f)
      a <- sweep(weight, 2, x$data$value, "*")
      p <- f(x)
      v <- rast_values(p)
      i <- which(!is.na(v$max))
      expect_gt(length(i), 0)
      a <- a[i, ]
      weight <- weight[i, ]
      v <- v[i, ]
      m1 <- largest(a, 1)
      expect_true(all(v$max >= m1 * (1 - 1e-6)))
      expect_true(all(v$max + v$max2 >= pmin(v$sum, m1 + largest(a, 2)) * (1 - 1e-6)))
      expect_true(all(v$contributors <= rowSums(weight > 1e-9) + 1e-6))
      expect_equal(sum(v$count), sum(rast_values(x)$count, na.rm = TRUE))
      expect_equal(sum(v$sum), sum(x$data$value))
    }
  }
})

test_that("methods can be combined for a logical variable, and with other resolutions", {
  x <- sdc_rast(enterprises, "fined", r = 400, min_count = 5)
  for (p in list(
    protect_smooth(protect_wavelet(x), bw = 400, keep_resolution = FALSE, smooth_fact = 2),
    aggregate(protect_wavelet(x)),
    protect_quadtree(protect_wavelet(x)),
    protect_wavelet(aggregate(protect_quadtree(x))),
    protect_wavelet(protect_smooth(x, bw = 400, keep_resolution = FALSE, smooth_fact = 2))
  )){
    v <- rast_values(p)
    expect_equal(p$support, "wavelet")
    expect_equal(sum(v$count, na.rm = TRUE), nrow(x$data))
    expect_equal(sum(v$sum, na.rm = TRUE), sum(x$data$value))
    expect_true(all(v$mean >= 0 & v$mean <= 1 + 1e-9, na.rm = TRUE))
    expect_true(sensitivity_score(p) >= 0)
    expect_s4_class(release_rast(p), "SpatRaster")
  }
})
