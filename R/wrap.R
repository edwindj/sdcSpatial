setOldClass("packed_sdc_rast")

#' Save and restore a sdc_rast
#'
#' A `sdc_rast` contains a pointer to memory, which is lost when it is stored with
#' [saveRDS()] or [save()], or sent to a parallel process. `wrap` turns the object into a
#' form that can be stored, `unwrap` restores it.
#'
#' The wrapped object still contains the original records (microdata).
#' @param x `sdc_rast` object, or for `unwrap` the result of `wrap`.
#' @param ... passed on to [terra::wrap()]
#' @return `wrap`: object of class `packed_sdc_rast`, `unwrap`: [sdc_rast()] object.
#' @example ./example/wrap.R
#' @rdname wrap
#' @importFrom terra wrap
#' @exportMethod wrap
setMethod("wrap", "sdc_rast", function(x, ...){
  x$value <- terra::wrap(x$value, ...)
  class(x) <- "packed_sdc_rast"
  x
})

#' @rdname wrap
#' @importFrom terra unwrap
#' @exportMethod unwrap
setMethod("unwrap", "packed_sdc_rast", function(x, ...){
  x$value <- terra::unwrap(x$value)
  class(x) <- "sdc_rast"
  x
})

#' @export
print.packed_sdc_rast <- function(x, ...){
  cat(
    "wrapped sdc_rast object, use unwrap() to restore it.\n",
    "  contains",
    nrow(x$data),
    "original records (microdata): do not share this object.\n"
  )
  invisible(x)
}
