#' Remove sensitive cells from raster
#'
#' `remove_sensitive` removes sensitive cells from a [sdc_rast()] or [sdc_raster()].
#' The sensitive cells, as found by [is_sensitive()] are set to NA.
#'
#' Removing sensitive cells is a protection method, which often is useful to
#' finalize map protection after other protection methods have been applied.
#' `mask_sensitive` and `remove_sensitive` are synonyms, to accommodate both
#' experienced `raster` users as well as sdc users.
#'
#' For a `sdc_rast` only the cells are removed, the original records are still in the object: use
#' [release_rast()] to get a map that can be shared. Protection steps after `remove_sensitive`
#' do not use the records of the removed cells.
#' @inheritParams is_sensitive
#' @param ... passed on to [is_sensitive()].
#' @return object of the same class as `x` with sensitive cells set to `NA`.
#' @example ./example/remove_sensitive.R
#' @export
#' @family sensitive
#' @family protection methods
remove_sensitive <- function(x, ...){
  UseMethod("remove_sensitive")
}

#' @rdname remove_sensitive
#' @export
remove_sensitive.sdc_raster <- function(
  x,
  max_risk = x$max_risk,
  min_count = x$min_count,
  ...
){
  # resetting the sensitivity settings
  x$max_risk <- max_risk
  x$min_count <- min_count

  # calculate sensitive stuff
  sensitive <- is_sensitive(x, ...)
  # removing/masking the data
  x$value <- raster::mask(x$value, sensitive, maskvalue = 1)
  x
}

#' @rdname remove_sensitive
#' @export
remove_sensitive.sdc_rast <- function(
  x,
  max_risk  = x$max_risk,
  min_count = x$min_count,
  ...
){
  # resetting the sensitivity settings
  x$max_risk <- max_risk
  x$min_count <- min_count

  x$value <- terra::mask(x$value, is_sensitive(x, ...), maskvalues = 1)
  x
}


#' @export
#' @rdname remove_sensitive
mask_sensitive <- remove_sensitive
