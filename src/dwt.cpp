
#include "dwt2.h"

// [[Rcpp::depends(RcppArmadillo)]]

// [[Rcpp::export]]
Rcpp::List dwt2_forward(
    const arma::mat& X,
    int J,
    std::string wavelet = "haar"
) {
  auto dwt = dwt2::forward(X, J, wavelet);

  return Rcpp::List::create(
    Rcpp::Named("coefficients") = dwt.coefficients,
    Rcpp::Named("nrow") = dwt.nrow,
    Rcpp::Named("ncol") = dwt.ncol,
    Rcpp::Named("prow") = dwt.prow,
    Rcpp::Named("pcol") = dwt.pcol,
    Rcpp::Named("J") = dwt.J,
    Rcpp::Named("wavelet") = dwt.wavelet
  );
}

// [[Rcpp::export]]
arma::mat dwt2_inverse(Rcpp::List obj) {

  dwt2::DWT2 dwt;

  dwt.coefficients = Rcpp::as<arma::mat>(obj["coefficients"]);
  dwt.nrow = Rcpp::as<int>(obj["nrow"]);
  dwt.ncol = Rcpp::as<int>(obj["ncol"]);
  dwt.prow = Rcpp::as<int>(obj["prow"]);
  dwt.pcol = Rcpp::as<int>(obj["pcol"]);
  dwt.J = Rcpp::as<int>(obj["J"]);
  dwt.wavelet = Rcpp::as<std::string>(obj["wavelet"]);

  return dwt2::inverse(dwt);
}

/*** R
X <- matrix(rnorm(3000 * 4000), 3000, 4000)

w <- dwt2_forward(X, J = 4, wavelet = "db4")

X2 <- dwt2_inverse(w)

max(abs(X - X2))
*/
