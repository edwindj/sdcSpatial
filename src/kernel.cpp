#include <Rcpp.h>
#include <RcppParallel.h>
#include <algorithm>
#include <vector>

// [[Rcpp::depends(RcppParallel)]]

using namespace RcppParallel;

// A pass of a kernel: offsets and weights. Values move from source (i, j) to
// target (i + row, j + col).
struct Pass {
  std::vector<int> row;
  std::vector<int> col;
  std::vector<double> w;

  Pass(Rcpp::IntegerVector row_, Rcpp::IntegerVector col_, Rcpp::NumericVector w_)
    : row(row_.begin(), row_.end()),
      col(col_.begin(), col_.end()),
      w(w_.begin(), w_.end()) {
    if (row.size() != w.size() || col.size() != w.size())
      Rcpp::stop("row, col and w must have the same length.");
  }

  std::size_t size() const { return w.size(); }
};

// Divides a matrix by the part of the kernel that is within the raster for each source
// cell, which preserves the total.
struct Normalize : public Worker {
  const RMatrix<double> in;
  RMatrix<double> out;
  const Pass& k;

  Normalize(const Rcpp::NumericMatrix& in_, Rcpp::NumericMatrix& out_, const Pass& k_)
    : in(in_), out(out_), k(k_) {}

  void operator()(std::size_t begin, std::size_t end) {
    const int nr = in.nrow(), nc = in.ncol();
    std::vector<double> norm(nr);

    for (int j = begin; j < (int) end; ++j) {
      std::fill(norm.begin(), norm.end(), 0.0);
      for (std::size_t o = 0; o < k.size(); ++o) {
        const int jj = j + k.col[o];
        if (jj < 0 || jj >= nc) continue;
        const int i0 = std::max(0, -k.row[o]);
        const int i1 = std::min(nr, nr - k.row[o]);
        for (int i = i0; i < i1; ++i) norm[i] += k.w[o];
      }
      for (int i = 0; i < nr; ++i) out(i, j) = in(i, j) / norm[i];
    }
  }
};

// weighted sum per target cell
struct KernelSum : public Worker {
  const RMatrix<double> in;
  RMatrix<double> out;
  const Pass& k;

  KernelSum(const Rcpp::NumericMatrix& in_, Rcpp::NumericMatrix& out_, const Pass& k_)
    : in(in_), out(out_), k(k_) {}

  void operator()(std::size_t begin, std::size_t end) {
    const int nr = in.nrow(), nc = in.ncol();

    for (int j = begin; j < (int) end; ++j) {
      double* y = out.begin() + (std::size_t) j * nr;
      for (std::size_t o = 0; o < k.size(); ++o) {
        const int jj = j - k.col[o];
        if (jj < 0 || jj >= nc) continue;
        const double* x = in.begin() + (std::size_t) jj * nr;
        const int d = k.row[o];
        const double w = k.w[o];
        const int i1 = std::min(nr, nr + d);
        for (int i = std::max(0, d); i < i1; ++i) y[i] += w * x[i - d];
      }
    }
  }
};

// two largest weighted values per target cell
struct KernelMax : public Worker {
  const RMatrix<double> in1;
  const RMatrix<double> in2;
  RMatrix<double> out1;
  RMatrix<double> out2;
  const Pass& k;

  KernelMax(const Rcpp::NumericMatrix& in1_, const Rcpp::NumericMatrix& in2_,
            Rcpp::NumericMatrix& out1_, Rcpp::NumericMatrix& out2_, const Pass& k_)
    : in1(in1_), in2(in2_), out1(out1_), out2(out2_), k(k_) {}

  void operator()(std::size_t begin, std::size_t end) {
    const int nr = in1.nrow(), nc = in1.ncol();

    for (int j = begin; j < (int) end; ++j) {
      double* m1 = out1.begin() + (std::size_t) j * nr;
      double* m2 = out2.begin() + (std::size_t) j * nr;
      for (std::size_t o = 0; o < k.size(); ++o) {
        const int jj = j - k.col[o];
        if (jj < 0 || jj >= nc) continue;
        const double* x1 = in1.begin() + (std::size_t) jj * nr;
        const double* x2 = in2.begin() + (std::size_t) jj * nr;
        const int d = k.row[o];
        const double w = k.w[o];
        const int i1 = std::min(nr, nr + d);
        for (int i = std::max(0, d); i < i1; ++i) {
          const double s1 = w * x1[i - d];
          const double s2 = w * x2[i - d];
          m2[i] = std::max(std::min(m1[i], s1), std::max(m2[i], s2));
          m1[i] = std::max(m1[i], s1);
        }
      }
    }
  }
};

Rcpp::NumericMatrix normalized(const Rcpp::NumericMatrix& m, const Pass& k) {
  Rcpp::NumericMatrix out(m.nrow(), m.ncol());
  Normalize worker(m, out, k);
  parallelFor(0, m.ncol(), worker);
  return out;
}

// [[Rcpp::export]]
Rcpp::NumericMatrix kernel_sum_cpp(
    Rcpp::NumericMatrix m,
    Rcpp::IntegerVector row,
    Rcpp::IntegerVector col,
    Rcpp::NumericVector w,
    bool normalize) {

  const Pass k(row, col, w);
  if (normalize) m = normalized(m, k);

  Rcpp::NumericMatrix out(m.nrow(), m.ncol());
  KernelSum worker(m, out, k);
  parallelFor(0, m.ncol(), worker);
  return out;
}

// [[Rcpp::export]]
Rcpp::List kernel_max_cpp(
    Rcpp::NumericMatrix max,
    Rcpp::NumericMatrix max2,
    Rcpp::IntegerVector row,
    Rcpp::IntegerVector col,
    Rcpp::NumericVector w,
    bool normalize) {

  if (max.nrow() != max2.nrow() || max.ncol() != max2.ncol())
    Rcpp::stop("max and max2 must have the same dimensions.");

  const Pass k(row, col, w);
  if (normalize) {
    max = normalized(max, k);
    max2 = normalized(max2, k);
  }

  Rcpp::NumericMatrix out1(max.nrow(), max.ncol());
  Rcpp::NumericMatrix out2(max.nrow(), max.ncol());
  KernelMax worker(max, max2, out1, out2, k);
  parallelFor(0, max.ncol(), worker);

  return Rcpp::List::create(
    Rcpp::Named("max") = out1,
    Rcpp::Named("max2") = out2
  );
}
