// [[Rcpp::depends(RcppArmadillo, RcppParallel)]]
// [[Rcpp::plugins(cpp11)]]

#include <RcppArmadillo.h>
#include <RcppParallel.h>
#include <vector>
#include <cmath>

using namespace RcppParallel;


// Normalization for each source position
std::vector<double> make_norm(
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

// Horizontal pass
struct Horizontal : public Worker {
  const double* X;
  double* Y;
  const double* w;
  const double* norm;
  int nr, nc, r;

  Horizontal(const arma::mat& x, arma::mat& y,
             const std::vector<double>& weights,
             const std::vector<double>& norms, int radius)
  : X(x.memptr()), Y(y.memptr()),
  w(weights.data()), norm(norms.data()),
  nr(x.n_rows), nc(x.n_cols), r(radius) {}

  void operator()(std::size_t begin, std::size_t end) {
    for (int i = begin; i < end; ++i) {
      for (int j = 0; j < nc; ++j) {
        double sum = 0.0;

        for (int k = -r; k <= r; ++k) {
          int jj = j + k;
          if (jj < 0 || jj >= nc) continue;

          sum += X[i + jj * nr] * w[-k + r] / norm[jj];
        }

        Y[i + j * nr] = sum;
      }
    }
  }
};

// Vertical pass
struct Vertical : public Worker {
  const double* X;
  double* Y;
  const double* w;
  const double* norm;
  int nr, nc, r;

  Vertical(const arma::mat& x, arma::mat& y,
           const std::vector<double>& weights,
           const std::vector<double>& norms, int radius)
  : X(x.memptr()), Y(y.memptr()),
  w(weights.data()), norm(norms.data()),
  nr(x.n_rows), nc(x.n_cols), r(radius) {}

  void operator()(std::size_t begin, std::size_t end) {
    for (int j = begin; j < end; ++j) {
      for (int i = 0; i < nr; ++i) {
        double sum = 0.0;

        for (int k = -r; k <= r; ++k) {
          int ii = i + k;
          if (ii < 0 || ii >= nr) continue;

          sum += X[ii + j * nr] * w[-k + r] / norm[ii];
        }

        Y[i + j * nr] = sum;
      }
    }
  }
};

// [[Rcpp::export]]
arma::mat kernel_smooth_mass(
  const arma::mat& X,
  double h) {

  if (h <= 0 || !std::isfinite(h))
    Rcpp::stop("Bandwidth must be positive and finite.");

  if (!X.is_finite() || arma::any(arma::vectorise(X) < 0))
    Rcpp::stop("X must contain finite, non-negative values.");

  int r = std::ceil(3.0 * h);

  std::vector<double> w(2 * r + 1);
  double total = 0.0;

  for (int k = -r; k <= r; ++k) {
    w[k + r] = std::exp(-0.5 * k * k / (h * h));
    total += w[k + r];
  }

  for (double& x : w) x /= total;

  auto norm_col = make_norm(X.n_cols, w, r);
  auto norm_row = make_norm(X.n_rows, w, r);

  // Reusable intermediate buffer
  arma::mat buffer(X.n_rows, X.n_cols);
  arma::mat out(X.n_rows, X.n_cols);

  Horizontal horizontal(X, buffer, w, norm_col, r);
  parallelFor(0, X.n_rows, horizontal);

  Vertical vertical(buffer, out, w, norm_row, r);
  parallelFor(0, X.n_cols, vertical);

  return out;
}
