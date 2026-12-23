#include <Rcpp.h>

// Checks a group number, which counts from 1 in R.
inline int group_index(int g, int n) {
  if (g == NA_INTEGER || g < 1 || g > n)
    Rcpp::stop("group must be between 1 and n.");
  return g - 1;
}

// total per group, missing values are skipped
// [[Rcpp::export]]
Rcpp::NumericVector group_sum(Rcpp::NumericVector value, Rcpp::IntegerVector group, int n) {
  if (value.size() != group.size())
    Rcpp::stop("value and group must have the same length.");

  Rcpp::NumericVector out(n);
  for (R_xlen_t i = 0; i < value.size(); ++i) {
    const int g = group_index(group[i], n);
    if (!Rcpp::NumericVector::is_na(value[i])) out[g] += value[i];
  }
  return out;
}

// The two largest values per group. max2 is 0 for a group with one value, both are NA
// for an empty group. Missing values are skipped.
// [[Rcpp::export]]
Rcpp::DataFrame largest_two(Rcpp::IntegerVector group, Rcpp::NumericVector value, int n) {
  if (value.size() != group.size())
    Rcpp::stop("value and group must have the same length.");

  Rcpp::NumericVector max(n, NA_REAL), max2(n, NA_REAL);
  std::vector<int> count(n, 0);

  for (R_xlen_t i = 0; i < value.size(); ++i) {
    const int g = group_index(group[i], n);
    const double v = value[i];
    if (Rcpp::NumericVector::is_na(v)) continue;

    if (count[g] == 0) {
      max[g] = v;
      max2[g] = 0;
    } else if (v > max[g]) {
      max2[g] = max[g];
      max[g] = v;
    } else if (count[g] == 1 || v > max2[g]) {
      max2[g] = v;
    }
    count[g] = 2 - (count[g] == 0);
  }
  return Rcpp::DataFrame::create(
    Rcpp::Named("max") = max,
    Rcpp::Named("max2") = max2
  );
}
