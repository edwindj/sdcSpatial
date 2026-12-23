#include "dwt2.h"
#include <RcppParallel.h>

// [[Rcpp::depends(RcppArmadillo, RcppParallel)]]

// The matrices with a value per coefficient have the layout of dwt2::forward. At level z, with
// r = nrow / 2^z and c = ncol / 2^z, coefficient (i, j) has its details at:
// - (i, j + c)     x direction
// - (i + r, j)     y direction
// - (i + r, j + c) diagonal
// and at the last level the approximation at (i, j).

using std::vector;

inline int mod(int a, int n) {
  const int m = a % n;
  return m < 0 ? m + n : m;
}

inline void check_size(const arma::mat& m, int J) {
  if (J < 1 || J > 10) Rcpp::stop("depth must be between 1 and 10.");
  const arma::uword size = arma::uword(1) << J;
  if (m.n_rows == 0 || m.n_cols == 0 || m.n_rows % size != 0 || m.n_cols % size != 0)
    Rcpp::stop("the number of rows and columns must be a multiple of 2^depth.");
}

// Filters that give the coefficients of level z directly from the data: coefficient k is the sum
// of f[i] * x[2^z * k + i].
struct Composite {
  vector<vector<double>> lo, hi; // index is the level, 0 is not used

  Composite(int J, const std::string& wavelet) {
    const dwt2::Wavelet w = dwt2::get_wavelet(wavelet);
    lo.push_back({1.0});
    hi.push_back({});
    for (int z = 1; z <= J; ++z) {
      lo.push_back(next(w.lo, lo[z - 1], 1 << (z - 1)));
      hi.push_back(next(w.hi, lo[z - 1], 1 << (z - 1)));
    }
  }

  static vector<double> next(const vector<double>& f, const vector<double>& previous, int step) {
    vector<double> out((f.size() - 1) * step + previous.size(), 0.0);
    for (std::size_t j = 0; j < f.size(); ++j)
      for (std::size_t i = 0; i < previous.size(); ++i)
        out[j * step + i] += f[j] * previous[i];
    return out;
  }

  static double largest(const vector<double>& f) {
    double m = 0;
    for (double v : f) m = std::max(m, std::abs(v));
    return m;
  }

  int size(int z) const { return lo[z].size(); }
};

// The composite low pass filter of the last level.
// [[Rcpp::export]]
Rcpp::NumericVector wavelet_scaling(int J, std::string wavelet) {
  return Rcpp::wrap(Composite(J, wavelet).lo[J]);
}

// Multiplies the coefficients of X with keep and transforms back.
// [[Rcpp::export]]
arma::mat wavelet_filter(const arma::mat& X, const arma::mat& keep, int J, std::string wavelet) {
  check_size(X, J);
  if (arma::size(X) != arma::size(keep)) Rcpp::stop("X and keep must have the same size.");
  dwt2::DWT2 dwt = dwt2::forward(X, J, wavelet);
  dwt.coefficients %= keep;
  return dwt2::inverse(dwt);
}

// The values of the filter of a coefficient, added per original cell
struct Folded {
  int start;
  vector<double> v;
};

// For one dimension: per level and coefficient the folded filters
struct Dimension {
  int n;                                 // number of cells after extension
  vector<vector<Folded>> lo, hi;         // [level][coefficient]

  Dimension(const Composite& f, const vector<int>& original, int J) : n(original.size()) {
    lo.resize(J + 1);
    hi.resize(J + 1);
    for (int z = 1; z <= J; ++z) {
      for (int k = 0; k < (n >> z); ++k) {
        lo[z].push_back(fold(f.lo[z], k << z, original));
        hi[z].push_back(fold(f.hi[z], k << z, original));
      }
    }
  }

  Folded fold(const vector<double>& f, int offset, const vector<int>& original) const {
    int first = original[offset % n], last = first;
    for (std::size_t i = 0; i < f.size(); ++i) {
      const int o = original[(offset + i) % n];
      first = std::min(first, o);
      last = std::max(last, o);
    }
    Folded out{first, vector<double>(last - first + 1, 0.0)};
    for (std::size_t i = 0; i < f.size(); ++i)
      out.v[original[(offset + i) % n] - first] += f[i];
    return out;
  }
};

inline void check_index(const vector<int>& index, int n) {
  for (int i : index) if (i < 0 || i >= n) Rcpp::stop("row or col is outside of the raster.");
}

// Number of records that support each coefficient. A detail is the difference between two
// sides, the cells with a positive and those with a negative weight. Its support is the number of
// records of the smallest side. Records with a weight less than min_weight times the largest
// weight do not count. If weighted, a record counts for its relative weight.
//
// A record can be in several cells after another protection method. records is the count of each cell, or 0
// when these can not be added, contributors is the number of records that determine the cell. The number of records
// of a side is at least the added records, and at least the contributors of one of its cells.
//
// records and contributors are matrices of the original raster, row and col (from 0) are the original row and column of each
// row and column after extension. The weights of copies are added, so each record counts once.
// [[Rcpp::export]]
arma::mat wavelet_support(
    const arma::mat& records,
    const arma::mat& contributors,
    std::vector<int> row,
    std::vector<int> col,
    int J,
    std::string wavelet,
    double min_weight,
    bool weighted) {

  if (arma::size(records) != arma::size(contributors))
    Rcpp::stop("records and contributors must have the same size.");
  check_index(row, records.n_rows);
  check_index(col, records.n_cols);
  const int nr = row.size(), nc = col.size();
  arma::mat out(nr, nc, arma::fill::zeros);
  check_size(out, J);
  const Composite f(J, wavelet);
  const Dimension rows(f, row, J), cols(f, col, J);
  auto largest_of = [](const Folded& g) { return Composite::largest(g.v); };

  for (int z = 1; z <= J; ++z) {
    const int r = nr >> z, c = nc >> z;
    // 0: approximation, 1: x, 2: y, 3: diagonal
    for (int d = (z == J ? 0 : 1); d < 4; ++d) {
      for (int j = 0; j < c; ++j) {
        Rcpp::checkUserInterrupt();
        const Folded& fx = ((d & 1) ? cols.hi : cols.lo)[z][j];
        const double top_x = largest_of(fx);
        for (int i = 0; i < r; ++i) {
          const Folded& fy = ((d & 2) ? rows.hi : rows.lo)[z][i];
          const double top = top_x * largest_of(fy);
          if (top < 1e-9) continue; // only copies that cancel out
          const double threshold = std::max(min_weight, 1e-9) * top;

          double positive = 0, negative = 0, most_positive = 0, most_negative = 0;
          const int sx = fx.v.size(), sy = fy.v.size();
          for (int b = 0; b < sx; ++b) {
            const double* n = records.colptr(fx.start + b) + fy.start;
            const double* m = contributors.colptr(fx.start + b) + fy.start;
            for (int a = 0; a < sy; ++a) {
              if (n[a] == 0 && m[a] == 0) continue;
              const double w = fy.v[a] * fx.v[b];
              if (std::abs(w) < threshold) continue;
              const double u = weighted ? std::abs(w) / top : 1.0;
              if (w > 0) {
                positive += u * n[a];
                most_positive = std::max(most_positive, u * m[a]);
              } else {
                negative += u * n[a];
                most_negative = std::max(most_negative, u * m[a]);
              }
            }
          }
          out(i + ((d & 2) ? r : 0), j + ((d & 1) ? c : 0)) =
            d == 0 ? std::max(positive + negative, std::max(most_positive, most_negative)) :
            std::min(std::max(positive, most_positive), std::max(negative, most_negative));
        }
      }
    }
  }
  return out;
}

// The records that determine a cell. The transform is orthogonal, so the weight of source s in
// target t is the sum over the coefficients that are kept of f(s) * f(t).
struct Layers {
  const arma::mat &sum, &count, &records, &contributors, &max, &max2;
};

struct Results {
  arma::mat contributors, sum, count, max, max2, added_max, added_max2;

  Results(int nr, int nc)
    : contributors(nr, nc, arma::fill::zeros), sum(nr, nc, arma::fill::zeros),
      count(nr, nc, arma::fill::zeros), max(nr, nc, arma::fill::zeros),
      max2(nr, nc, arma::fill::zeros), added_max(nr, nc, arma::fill::zeros),
      added_max2(nr, nc, arma::fill::zeros) {}
};

struct Contributions : public RcppParallel::Worker {
  const Layers in;
  const arma::mat& keep;
  const Composite& f;
  const Dimension &rows, &cols;
  const vector<int>& cells;              // targets: number by column, original raster
  const vector<int> &row_at, &col_at;    // position of an original row, column after extension
  const int J;
  const double min_weight;
  const bool weighted;
  Results& out;

  Contributions(const Layers& in_, const arma::mat& keep_, const Composite& f_, const Dimension& rows_,
                const Dimension& cols_, const vector<int>& cells_, const vector<int>& row_at_,
                const vector<int>& col_at_, int J_, double min_weight_, bool weighted_,
                Results& out_)
    : in(in_), keep(keep_), f(f_), rows(rows_), cols(cols_),
      cells(cells_), row_at(row_at_), col_at(col_at_), J(J_), min_weight(min_weight_),
      weighted(weighted_), out(out_) {}

  void operator()(std::size_t begin, std::size_t end) {
    const int nr = in.count.n_rows, nc = in.count.n_cols;
    arma::mat K(nr, nc, arma::fill::zeros);
    vector<double> R(nc, 0.0);

    for (std::size_t t = begin; t < end; ++t) {
      const int ti = cells[t] % nr, tj = cells[t] / nr;
      const int y = row_at[ti], x = col_at[tj];
      int r0 = nr, r1 = -1, c0 = nc, c1 = -1; // part of K that is used

      for (int z = 1; z <= J; ++z) {
        const int nk = cols.n >> z, nl = rows.n >> z, S = f.size(z);
        const int k1 = x >> z, k0 = (x - S + (1 << z)) >> z;
        const int l1 = y >> z, l0 = (y - S + (1 << z)) >> z;

        for (int l = l0; l <= l1; ++l) {
          const int ll = mod(l, nl), a = y - l * (1 << z);
          for (int high = 0; high < 2; ++high) {
            const double wy = high ? f.hi[z][a] : f.lo[z][a];
            int s0 = nc, s1 = -1;

            for (int k = k0; k <= k1; ++k) {
              const int kk = mod(k, nk), b = x - k * (1 << z);
              const int i = ll + (high ? nl : 0);
              const double keep_lo = (high || z == J) ? keep(i, kk) : 0.0;
              const double w_lo = keep_lo * f.lo[z][b];
              const double w_hi = keep(i, kk + nk) * f.hi[z][b];
              if (w_lo != 0) add(R, cols.lo[z][kk], w_lo, s0, s1);
              if (w_hi != 0) add(R, cols.hi[z][kk], w_hi, s0, s1);
            }
            if (s1 < s0) continue;

            const Folded& fy = high ? rows.hi[z][ll] : rows.lo[z][ll];
            const int size = fy.v.size();
            for (int s = s0; s <= s1; ++s) {
              const double w = wy * R[s];
              double* out = K.colptr(s) + fy.start;
              for (int e = 0; e < size; ++e) out[e] += w * fy.v[e];
              R[s] = 0.0;
            }
            r0 = std::min(r0, fy.start);
            r1 = std::max(r1, fy.start + size - 1);
            c0 = std::min(c0, s0);
            c1 = std::max(c1, s1);
          }
        }
      }
      summarize(K, r0, r1, c0, c1, ti, tj);
    }
  }

  static void add(vector<double>& R, const Folded& g, double w, int& s0, int& s1) {
    const int size = g.v.size();
    for (int e = 0; e < size; ++e) R[g.start + e] += w * g.v[e];
    s0 = std::min(s0, g.start);
    s1 = std::max(s1, g.start + size - 1);
  }

  void summarize(arma::mat& K, int r0, int r1, int c0, int c1, int ti, int tj) {
    double top = 0;
    for (int j = c0; j <= c1; ++j)
      for (int i = r0; i <= r1; ++i)
        if (in.count(i, j) > 0) top = std::max(top, K(i, j));

    // smaller weights are rounding errors
    const double tiny = 1e-9;
    const double threshold = std::max(tiny, min_weight * top);
    double records = 0, most = 0, v1 = 0, v2 = 0, s = 0, c = 0, a1 = 0, a2 = 0;
    for (int j = c0; j <= c1; ++j) {
      for (int i = r0; i <= r1; ++i) {
        const double w = K(i, j);
        K(i, j) = 0.0;
        if (w < tiny || in.count(i, j) <= 0) continue;
        if (w >= threshold) {
          const double u = weighted ? w / top : 1.0;
          records += u * in.records(i, j);
          most = std::max(most, u * in.contributors(i, j));
        }
        s += w * in.sum(i, j);
        c += w * in.count(i, j);
        const double a = w * in.max(i, j), b = w * in.max2(i, j);
        v2 = std::max(std::min(v1, a), std::max(v2, b));
        v1 = std::max(v1, a);
        a1 += a;
        a2 += b;
      }
    }
    out.contributors(ti, tj) = std::max(records, most);
    out.sum(ti, tj) = s;
    out.count(ti, tj) = c;
    out.max(ti, tj) = v1;
    out.max2(ti, tj) = v2;
    out.added_max(ti, tj) = a1;
    out.added_max2(ti, tj) = a2;
  }
};

// The records with a positive weight in each cell after wavelet_filter: their weighted sum and count, the
// two largest weighted values, and the number of records, with min_weight and weighted as in
// wavelet_support, but relative to the largest weight in the cell.
//
// Negative weights are not used: sum and count can both cancel out to almost zero, and then their ratio
// has no meaning. The ratio of the weighted sum and count is within the range of the means of the cells.
//
// max and max2 are exact when a record is in one cell. Otherwise use added_max and added_max2, the weighted sums.
// records and contributors: see wavelet_support.
//
// sum to max2 are matrices of the original raster. row and col (from 0) are the original row and
// column of each row and column of keep, first_row and first_col are the positions of the original raster
// in keep. cells are the cells to calculate (from 0, by column), others are 0.
// [[Rcpp::export]]
Rcpp::List wavelet_contributions(
    const arma::mat& sum,
    const arma::mat& count,
    const arma::mat& records,
    const arma::mat& contributors,
    const arma::mat& max,
    const arma::mat& max2,
    const arma::mat& keep,
    std::vector<int> row,
    std::vector<int> col,
    int first_row,
    int first_col,
    std::vector<int> cells,
    int J,
    std::string wavelet,
    double min_weight,
    bool weighted) {

  check_size(keep, J);
  const int nr = count.n_rows, nc = count.n_cols;
  if (arma::size(count) != arma::size(sum) || arma::size(count) != arma::size(max) ||
      arma::size(count) != arma::size(max2) || arma::size(count) != arma::size(records) ||
      arma::size(count) != arma::size(contributors))
    Rcpp::stop("the layers must have the same size.");
  if (row.size() != keep.n_rows || col.size() != keep.n_cols)
    Rcpp::stop("row and col must match the size of keep.");
  check_index(row, nr);
  check_index(col, nc);
  for (int i : cells) if (i < 0 || i >= nr * nc) Rcpp::stop("cells are outside of the raster.");
  if (first_row < 0 || first_col < 0 || first_row + nr > (int) row.size() ||
      first_col + nc > (int) col.size())
    Rcpp::stop("the raster does not fit in keep.");

  const Composite f(J, wavelet);
  if (f.size(J) > (int) row.size() || f.size(J) > (int) col.size())
    Rcpp::stop("keep is too small for this wavelet and depth.");
  const Dimension rows(f, row, J), cols(f, col, J);

  vector<int> row_at(nr), col_at(nc);
  for (int i = 0; i < nr; ++i) row_at[i] = first_row + i;
  for (int j = 0; j < nc; ++j) col_at[j] = first_col + j;

  Results out(nr, nc);
  const Layers in{sum, count, records, contributors, max, max2};
  Contributions worker(in, keep, f, rows, cols, cells, row_at, col_at, J,
                       min_weight, weighted, out);
  // in parts, so the user can interrupt
  const std::size_t part = 20000;
  for (std::size_t b = 0; b < cells.size(); b += part) {
    Rcpp::checkUserInterrupt();
    RcppParallel::parallelFor(b, std::min(cells.size(), b + part), worker, 64);
  }

  return Rcpp::List::create(
    Rcpp::Named("contributors") = out.contributors,
    Rcpp::Named("sum") = out.sum,
    Rcpp::Named("count") = out.count,
    Rcpp::Named("max") = out.max,
    Rcpp::Named("max2") = out.max2,
    Rcpp::Named("added_max") = out.added_max,
    Rcpp::Named("added_max2") = out.added_max2
  );
}

// Removes the finest details that are left at the given cells (from 0, positions in keep). Of these
// the details are removed that have at least part times the largest weight in the cell.
// Returns the new keep, and which cells are touched by the removed details.
// [[Rcpp::export]]
Rcpp::List remove_finest(
    const arma::mat& keep,
    std::vector<int> row,
    std::vector<int> col,
    int J,
    std::string wavelet,
    double part) {

  check_size(keep, J);
  if (row.size() != col.size()) Rcpp::stop("row and col must have the same length.");
  const Composite f(J, wavelet);
  const int nr = keep.n_rows, nc = keep.n_cols;
  arma::mat out = keep;

  for (std::size_t t = 0; t < row.size(); ++t) {
    const int y = row[t], x = col[t];
    for (int z = 1; z <= J; ++z) {
      const int r = nr >> z, c = nc >> z, S = f.size(z);
      const int k0 = (x - S + (1 << z)) >> z, k1 = x >> z;
      const int l0 = (y - S + (1 << z)) >> z, l1 = y >> z;

      double largest = 0;
      for (int pass = 0; pass < 2; ++pass) {
        for (int k = k0; k <= k1; ++k) {
          for (int l = l0; l <= l1; ++l) {
            const int a = y - l * (1 << z), b = x - k * (1 << z);
            for (int d = 1; d < 4; ++d) {
              const int i = mod(l, r) + ((d & 2) ? r : 0), j = mod(k, c) + ((d & 1) ? c : 0);
              // from the original, so the result does not depend on the order of the cells
              if (keep(i, j) == 0) continue;
              const double w = std::abs(((d & 2) ? f.hi : f.lo)[z][a] * ((d & 1) ? f.hi : f.lo)[z][b]);
              if (w < 1e-12) continue;
              if (pass == 0) largest = std::max(largest, w);
              else if (w >= part * largest * (1 - 1e-9)) out(i, j) = 0;
            }
          }
        }
        if (largest == 0) break;
      }
      if (largest > 0) break;
    }
  }

  arma::mat touched(nr, nc, arma::fill::zeros);
  for (int z = 1; z <= J; ++z) {
    const int r = nr >> z, c = nc >> z, S = f.size(z);
    for (int j = 0; j < c; ++j) {
      for (int i = 0; i < r; ++i) {
        if (out(i, j + c) == keep(i, j + c) && out(i + r, j) == keep(i + r, j) &&
            out(i + r, j + c) == keep(i + r, j + c)) continue;
        for (int b = 0; b < S; ++b)
          for (int a = 0; a < S; ++a)
            touched(((i << z) + a) % nr, ((j << z) + b) % nc) = 1;
      }
    }
  }
  return Rcpp::List::create(
    Rcpp::Named("keep") = out,
    Rcpp::Named("touched") = touched
  );
}
