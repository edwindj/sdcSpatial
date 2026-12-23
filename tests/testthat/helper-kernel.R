# Plain R versions of the C++ code in src/kernel.cpp, these are the reference for the tests.

# moves the values of a matrix, and fills with 0
shift_matrix <- function(m, row, col){
  out <- matrix(0, nrow(m), ncol(m))
  to_r <- seq_len(nrow(m)) + row
  to_c <- seq_len(ncol(m)) + col
  ok_r <- to_r >= 1 & to_r <= nrow(m)
  ok_c <- to_c >= 1 & to_c <= ncol(m)
  out[to_r[ok_r], to_c[ok_c]] <- m[ok_r, ok_c]
  out
}

# Part of the kernel that is within the raster for each source cell. Dividing by it
# preserves the total.
kernel_norm <- function(m, k){
  one <- matrix(1, nrow(m), ncol(m))
  norm <- 0
  for (i in seq_len(nrow(k))){
    norm <- norm + k$w[i] * shift_matrix(one, -k$row[i], -k$col[i])
  }
  norm
}

kernel_sum_r <- function(m, k, normalize = TRUE){
  if (normalize){
    m <- m / kernel_norm(m, k)
  }
  out <- 0
  for (i in seq_len(nrow(k))){
    out <- out + k$w[i] * shift_matrix(m, k$row[i], k$col[i])
  }
  out
}

# the two largest weighted contributions, same as kernel_sum but with maximum instead of sum
kernel_max_r <- function(max, max2, k, normalize = TRUE){
  norm <- if (normalize) kernel_norm(max, k) else 1
  max <- max / norm
  max2 <- max2 / norm

  m1 <- m2 <- matrix(0, nrow(max), ncol(max))
  for (i in seq_len(nrow(k))){
    s1 <- k$w[i] * shift_matrix(max, k$row[i], k$col[i])
    s2 <- k$w[i] * shift_matrix(max2, k$row[i], k$col[i])
    m2 <- pmax(pmin(m1, s1), m2, s2)
    m1 <- pmax(m1, s1)
  }
  list(max = m1, max2 = m2)
}

# reference for src/group.cpp
largest_two_r <- function(group, value, n){
  o <- order(group, -value)
  group <- group[o]
  value <- as.numeric(value[o])
  is_first <- !duplicated(group)
  first <- which(is_first)
  # directly after the first, and in the same group
  second <- which(!is_first & c(FALSE, is_first[-length(is_first)]))

  out <- data.frame(max = rep(NA_real_, n), max2 = rep(NA_real_, n))
  out$max[group[first]] <- value[first]
  out$max2[group[first]] <- 0
  out$max2[group[second]] <- value[second]
  out
}
