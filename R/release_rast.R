#' Get a map that can be released
#'
#' `release_rast` removes the sensitive cells and returns only the requested layers, without the
#' original records and without the largest contributions (`max` and `max2`), which are
#' values of individual records.
#'
#' `release_rast` does not protect the map in another way: use the `protect_` functions first,
#' to prevent that many cells are removed.
#' @param x [sdc_rast()] object
#' @param value `character` layers to be released: one or more of "mean", "sum" and "count".
#' @param ... passed on to [remove_sensitive()], e.g. `min_count`.
#' @return [terra::SpatRaster-class] object
#' @export
#' @example ./example/release_rast.R
#' @family sensitive
#' @family protection methods
release_rast <- function(x, value = "mean", ...){
  assert_sdc_rast(x)
  value <- match.arg(value, c("mean", "sum", "count"), several.ok = TRUE)

  safe <- remove_sensitive(x, ...)$value
  v <- terra::values(safe)[, value, drop = FALSE]
  # a new raster, so nothing of the other layers is left
  terra::rast(
    terra::rast(safe, nlyrs = 1),
    nlyrs = length(value),
    names = value,
    vals = v
  )
}
