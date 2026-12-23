#' @export
summary.sdc_raster <- function(object, ...){
  x <- object
  r <- x$value

  summ <- cbind(
    summary(r$sum),
    summary(r$count)
  )
  colnames(summ) <- c("sum", "count")

  structure(
    list(
      type = x$type,
      sensitivity_score = sensitivity_score(x),
      summary = summ
    ),
    class = "sdc_raster_summary"
  )
}

#' @export
print.sdc_raster_summary <- function(x, ...){
  cat(x$type, "sdc_raster object, mean sensitivity score [0,1]:", x$sensitivity_score, "\n")
  print(x$summary, ...)
  invisible(x)
}

#' @export
summary.sdc_rast <- function(object, ...){
  v <- terra::values(object$value[[c("sum", "count")]])

  structure(
    list(
      type = object$type,
      sensitivity_score = sensitivity_score(object),
      summary = apply(v, 2, function(l) c(summary(l[!is.na(l)]), "NA's" = sum(is.na(l))))
    ),
    class = "sdc_rast_summary"
  )
}

#' @export
print.sdc_rast_summary <- function(x, ...){
  cat(x$type, "sdc_rast object, mean sensitivity score [0,1]:", x$sensitivity_score, "\n")
  print(x$summary, ...)
  invisible(x)
}
