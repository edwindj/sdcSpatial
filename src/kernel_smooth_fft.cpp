
#include <RcppArmadillo.h>
#include <cmath>
#include <vector>

using namespace arma;

// [[Rcpp::depends(RcppArmadillo)]]
// [[Rcpp::plugins(cpp11)]]

// Boundary normalization
std::vector<double> make_norm_fft(
    int n, const std::vector<double>& w, int r) {

  std::vector<double> norm(n, 0.0);

  for (int i = 0; i < n; ++i) {
    for (int k = -r; k <= r; ++k) {
      int j = i + k;
      if (j >= 0 && j < n)
        norm[i] += w[k + r];
    }
  }

  return norm;
}

// [[Rcpp::export]]
arma::mat kernel_smooth_fft(
    const arma::mat& X,
    double h) {

  if (h <= 0.0 || !std::isfinite(h))
    Rcpp::stop("Bandwidth must be positive and finite.");

  if (X.n_rows == 0 || X.n_cols == 0)
    Rcpp::stop("X must not be empty.");

  if (!X.is_finite() || X.min() < 0.0)
    Rcpp::stop("X must contain finite, non-negative values.");

  const int nr = X.n_rows;
  const int nc = X.n_cols;
  const int r = std::ceil(3.0 * h);

  // 1. Gaussian kernel
  std::vector<double> w(2 * r + 1);
  double total = 0.0;

  for (int k = -r; k <= r; ++k) {
    w[k + r] = std::exp(
      -0.5 * k * k / (h * h));
    total += w[k + r];
  }

  for (double& v : w)
    v /= total;

  // 2. Boundary correction
  auto norm_row = make_norm_fft(nr, w, r);
  auto norm_col = make_norm_fft(nc, w, r);

  // 3. Padding for linear (not circular) convolution
  const int pr = nr + 2 * r;
  const int pc = nc + 2 * r;

  arma::mat A(pr, pc, fill::zeros);

  for (int j = 0; j < nc; ++j) {
    for (int i = 0; i < nr; ++i) {
      A(i + r, j + r) =
        X(i, j) / (norm_row[i] * norm_col[j]);
    }
  }

  // 4. FFT of weighted input
  arma::cx_mat FA = arma::fft2(A);
  A.reset();

  // 5. Construct padded 2D Gaussian kernel
  arma::mat K(pr, pc, fill::zeros);

  for (int dj = -r; dj <= r; ++dj) {
    for (int di = -r; di <= r; ++di) {

      int ki = (di >= 0) ? di : pr + di;
      int kj = (dj >= 0) ? dj : pc + dj;

      K(ki, kj) = w[di + r] * w[dj + r];
    }
  }

  // 6. FFT convolution
  arma::cx_mat FK = arma::fft2(K);
  K.reset();

  FA %= FK;
  FK.reset();

  arma::cx_mat C = arma::ifft2(FA);
  FA.reset();

  // 7. Extract original spatial extent
  arma::mat out(nr, nc);

  for (int j = 0; j < nc; ++j) {
    for (int i = 0; i < nr; ++i) {
      out(i, j) = std::max(
        0.0, C(i + r, j + r).real());
    }
  }

  C.reset();

  // 8. Correct small numerical mass errors
  double mass_in = arma::accu(X);
  double mass_out = arma::accu(out);

  if (mass_out > 0.0)
    out *= mass_in / mass_out;

  return out;
}
