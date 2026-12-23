
#ifndef DWT2_H
#define DWT2_H

#include <RcppArmadillo.h>
#include <vector>
#include <cmath>
#include <string>
#include <algorithm>
#include <stdexcept>

namespace dwt2 {

  using arma::mat;
  using std::vector;

  struct Wavelet {
    vector<double> lo;
    vector<double> hi;
  };

  inline Wavelet get_wavelet(const std::string& name) {

    Wavelet w;

    if (name == "haar") {
      w.lo = {
        0.7071067811865475,
        0.7071067811865475
      };
    }
    else if (name == "db2") {
      w.lo = {
        0.4829629131445341,
        0.8365163037378079,
        0.2241438680420134,
        -0.1294095225512604
      };
    }
    else if (name == "db4") {
      w.lo = {
        0.2303778133088964,
        0.7148465705529154,
        0.6308807679298587,
        -0.0279837694168599,
        -0.1870348117190931,
        0.0308413818355607,
        0.0328830116668852,
        -0.0105974017850690
      };
    }
    else if (name == "la8") {
      w.lo = {
        -0.0757657147892733,
        -0.0296355276459985,
        0.4976186676320155,
        0.8037387518059161,
        0.2978577956052774,
        -0.0992195435768472,
        -0.0126039672620378,
        0.0322231006040427
      };
    }
    else {
      throw std::invalid_argument("Unknown wavelet: " + name);
    }

    const int L = w.lo.size();
    w.hi.resize(L);

    // Quadrature mirror filter
    for (int i = 0; i < L; ++i) {
      w.hi[i] = (i % 2 == 0 ? 1.0 : -1.0)
      * w.lo[L - 1 - i];
    }

    return w;
  }


  // One-dimensional forward transform.
  // Input length must be even.
  inline void forward1d(
    const vector<double>& x,
    vector<double>& lo,
    vector<double>& hi,
    const Wavelet& w
  ) {
    const int N = x.size();
    const int L = w.lo.size();

    lo.resize(N / 2);
    hi.resize(N / 2);

    for (int k = 0; k < N / 2; ++k) {
      double a = 0.0, d = 0.0;

      for (int j = 0; j < L; ++j) {
        const int idx = (2 * k + j) % N;
        a += w.lo[j] * x[idx];
        d += w.hi[j] * x[idx];
      }

      lo[k] = a;
      hi[k] = d;
    }
  }


  // One-dimensional inverse transform.
  inline void inverse1d(
    const vector<double>& lo,
    const vector<double>& hi,
    vector<double>& x,
    const Wavelet& w
  ) {
    const int N = 2 * lo.size();
    const int L = w.lo.size();

    x.assign(N, 0.0);

    for (int k = 0; k < N / 2; ++k) {
      for (int j = 0; j < L; ++j) {
        const int idx = (2 * k + j) % N;

        x[idx] += w.lo[j] * lo[k]
        + w.hi[j] * hi[k];
      }
    }
  }


  struct DWT2 {
    mat coefficients;
    int nrow;
    int ncol;
    int prow;
    int pcol;
    int J;
    std::string wavelet;
  };


  // Forward 2D DWT.
  inline DWT2 forward(
    const mat& X,
    int J,
    const std::string& wavelet
  ) {
    if (X.n_rows == 0 || X.n_cols == 0)
      throw std::invalid_argument("Empty matrix");

    if (J < 0)
      throw std::invalid_argument("J must be non-negative");

    if (J >= 30)
      throw std::invalid_argument("J is too large");

    const int scale = 1 << J;

    const int nr = X.n_rows;
    const int nc = X.n_cols;

    const int pr = ((nr + scale - 1) / scale) * scale;
    const int pc = ((nc + scale - 1) / scale) * scale;

    // Periodic padding.
    mat A(pr, pc);

    for (int j = 0; j < pc; ++j)
      for (int i = 0; i < pr; ++i)
        A(i, j) = X(i % nr, j % nc);

    const Wavelet w = get_wavelet(wavelet);

    if (J > 0 &&
        (pr / (scale / 2) < (int) w.lo.size() ||
         pc / (scale / 2) < (int) w.lo.size())) {
      throw std::invalid_argument(
          "Matrix too small for this wavelet and J");
    }

    mat tmp(pr, pc);

    vector<double> x, lo, hi;

    int r = pr;
    int c = pc;

    for (int level = 1; level <= J; ++level) {

      // Transform rows (x direction).
      for (int i = 0; i < r; ++i) {

        x.resize(c);

        for (int j = 0; j < c; ++j)
          x[j] = A(i, j);

        forward1d(x, lo, hi, w);

        for (int j = 0; j < c / 2; ++j) {
          tmp(i, j)       = lo[j];
          tmp(i, j+c/2)   = hi[j];
        }
      }

      // Transform columns (y direction).
      for (int j = 0; j < c; ++j) {

        x.resize(r);

        for (int i = 0; i < r; ++i)
          x[i] = tmp(i, j);

        forward1d(x, lo, hi, w);

        for (int i = 0; i < r / 2; ++i) {
          A(i, j)       = lo[i];
          A(i+r/2, j)   = hi[i];
        }
      }

      r /= 2;
      c /= 2;
    }

    return {std::move(A), nr, nc, pr, pc, J, wavelet};
  }


  // Inverse 2D DWT.
  inline mat inverse(const DWT2& dwt) {

    mat A = dwt.coefficients;
    mat tmp(dwt.prow, dwt.pcol);

    const Wavelet w = get_wavelet(dwt.wavelet);

    vector<double> lo, hi, x;

    int r = dwt.prow >> dwt.J;
    int c = dwt.pcol >> dwt.J;

    for (int level = dwt.J; level >= 1; --level) {

      // Inverse columns: both the low and the high half.
      for (int j = 0; j < 2*c; ++j) {

        lo.resize(r);
        hi.resize(r);

        for (int i = 0; i < r; ++i) {
          lo[i] = A(i, j);
          hi[i] = A(i+r, j);
        }

        inverse1d(lo, hi, x, w);

        for (int i = 0; i < 2*r; ++i)
          tmp(i, j) = x[i];
      }

      // Inverse rows.
      for (int i = 0; i < 2*r; ++i) {

        lo.resize(c);
        hi.resize(c);

        for (int j = 0; j < c; ++j) {
          lo[j] = tmp(i, j);
          hi[j] = tmp(i, j+c);
        }

        inverse1d(lo, hi, x, w);

        for (int j = 0; j < 2*c; ++j)
          A(i, j) = x[j];
      }

      r *= 2;
      c *= 2;
    }

    return A.submat(
      0, 0,
      dwt.nrow - 1,
      dwt.ncol - 1
    );
  }


  template <typename Filter>
  inline void filter_details(
      DWT2& dwt,
      Filter&& keep
  ) {
    const int nr = dwt.prow;
    const int nc = dwt.pcol;

    for (int level = 1; level <= dwt.J; ++level) {

      const int scale = 1 << level;
      const int r = nr / scale;
      const int c = nc / scale;

      // Three detail sub-bands.
      // 0 = high x, low y
      // 1 = low x, high y
      // 2 = high x, high y

      for (int orientation = 0; orientation < 3; ++orientation) {

        const int r0 = orientation == 0 ? 0 : r;
        const int c0 = orientation == 1 ? 0 : c;

        for (int j = 0; j < c; ++j) {
          for (int i = 0; i < r; ++i) {

            const int row = r0 + i;
            const int col = c0 + j;

            // Position in original coordinate system.
            double y = (i + 0.5) * scale - 0.5;
            double x = (j + 0.5) * scale - 0.5;

            // Periodic coordinate mapping.
            x = std::fmod(x, dwt.ncol);
            y = std::fmod(y, dwt.nrow);

            double& value = dwt.coefficients(row, col);

            if (!keep(x, y, level, orientation, value))
              value = 0.0;
          }
        }
      }
    }
  }
} // namespace dwt2

#endif
