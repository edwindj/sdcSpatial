// [[Rcpp::depends(RcppArmadillo, RcppParallel)]]
// [[Rcpp::plugins(cpp11)]]

#include <RcppArmadillo.h>
#include <RcppParallel.h>
#include <vector>
#include <cmath>
#include <algorithm>

using namespace RcppParallel;

// Calculate boundary normalization
std::vector<double> make_norm_t(
    int n, const std::vector<double>& w, int r) {

  std::vector<double> norm(n, 0.0);

  for (int i = 0; i < n; ++i)
    for (int k = -r; k <= r; ++k) {
      int j = i + k;
      if (j >= 0 && j < n)
        norm[i] += w[k + r];
    }

  return norm;
}

// Process independent output row tiles
struct TiledSmooth : public Worker {

  const double* X;
  double* Y;
  const double* w;
  const double* norm_row;
  const double* norm_col;

  int nr, nc, r, tile_size;

  TiledSmooth(
    const arma::mat& x,
    arma::mat& y,
    const std::vector<double>& weights,
    const std::vector<double>& row_norm,
    const std::vector<double>& col_norm,
    int radius, int tile)
    : X(x.memptr()), Y(y.memptr()),
      w(weights.data()),
      norm_row(row_norm.data()),
      norm_col(col_norm.data()),
      nr(x.n_rows), nc(x.n_cols),
      r(radius), tile_size(tile) {}

  void operator()(std::size_t begin,
                std::size_t end) {

    for (std::size_t t = begin; t < end; ++t) {

      // Output rows belonging to this tile
      int i0 = t * tile_size;
      int i1 = std::min(i0 + tile_size, nr);

      // Source rows needed, including vertical halo
      int s0 = std::max(0, i0 - r);
      int s1 = std::min(nr, i1 + r);

      int ns = s1 - s0;

      // Temporary horizontal convolution buffer
      std::vector<double> tmp(
          static_cast<std::size_t>(ns) * nc);

      // Step 1: horizontal convolution
      for (int i = s0; i < s1; ++i) {
        for (int j = 0; j < nc; ++j) {

          double sum = 0.0;

          for (int k = -r; k <= r; ++k) {
            int jj = j + k;

            if (jj < 0 || jj >= nc)
              continue;

            sum += X[i + jj * nr] *
              w[-k + r] / norm_col[jj];
          }

          tmp[(i - s0) * nc + j] = sum;
        }
      }

      // Step 2: vertical convolution
      for (int i = i0; i < i1; ++i) {
        for (int j = 0; j < nc; ++j) {

          double sum = 0.0;

          for (int k = -r; k <= r; ++k) {
            int ii = i + k;

            if (ii < 0 || ii >= nr)
              continue;

            sum += tmp[(ii - s0) * nc + j] *
              w[-k + r] / norm_row[ii];
          }

          Y[i + j * nr] = sum;
        }
      }
    }
  }
};

// [[Rcpp::depends(RcppArmadillo, RcppParallel)]]
// [[Rcpp::plugins(cpp11)]]
// [[Rcpp::export]]
arma::mat kernel_smooth_tiled(
    const arma::mat& X,
    double h,
    int tile_size = 128) {

  if (h <= 0.0 || !std::isfinite(h))
    Rcpp::stop("Bandwidth must be positive and finite.");

  if (tile_size < 1)
    Rcpp::stop("tile_size must be positive.");

  if (!X.is_finite() || X.min() < 0.0)
    Rcpp::stop("X must contain finite, non-negative values.");

  int nr = X.n_rows;
  int nc = X.n_cols;
  int r = std::ceil(3.0 * h);

  // Gaussian kernel
  std::vector<double> w(2 * r + 1);
  double total = 0.0;

  for (int k = -r; k <= r; ++k) {
    w[k + r] = std::exp(
      -0.5 * k * k / (h * h));
    total += w[k + r];
  }

  for (double& x : w)
    x /= total;

  // Boundary normalization
  auto norm_row = make_norm_t(nr, w, r);
  auto norm_col = make_norm_t(nc, w, r);

  // Only full-size additional matrix
  arma::mat out(nr, nc);

  TiledSmooth worker(
      X, out, w, norm_row, norm_col,
      r, tile_size);

  int ntiles = (nr + tile_size - 1) / tile_size;

  parallelFor(0, ntiles, worker, 1);

  return out;
}
