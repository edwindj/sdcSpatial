#' hellinger distance
#'
#' Hellinger distance calculates the difference between two
#' probability distributions. It is 0 when they are equal and 1 when they do not
#' overlap.
#'
#' @param x matrix
#' @param y matrix
#' @param ... not used at the moment
#' @param normalize `logical`, should `x` and `y` be scaled to sum to 1?
#' @return `numeric` distance
#' @export
hellinger_distance <- function(x, y, ..., normalize = TRUE){
  if (!identical(dim(x), dim(y))){
    stop("dimensions of x and y should be same", call. = FALSE)
  }

  # normalize
  if (isTRUE(normalize)){
    x <- x/sum(x)
    y <- y/sum(y)
  }

  # hellinger distance
  sqrt(sum((sqrt(x) - sqrt(y))^2) / 2)
}
