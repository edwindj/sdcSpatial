#' Calculate disclosure risk for raster cells
#'
#' The disclosure risk function is used by [is_sensitive()] to determine the risk of
#' a `raster` cell. It returns a score between 0 and 1 for cells that have a finite
#' value (otherwise `NA`).
#'
#' Different risk functions include:
#'
#' - external (numeric variable), calculates how much the largest value
#' comprises the total sum within a cell
#' - internal (numeric variable), calculates how much the largest value
#' comprises the sum without the second largest value
#' - discrete (logical variable), calculates the fraction of `TRUE` vs `FALSE`
#'
#' @param x [sdc_rast()] or [sdc_raster()] object.
#' @param risk_type `character`: "external", "internal", "discrete".
#' @param ... not used at the moment
#' @return raster with the disclosure risk: [terra::SpatRaster-class] for a `sdc_rast`,
#' [raster::raster()] for a `sdc_raster`.
#'
#' For a `sdc_rast` a cell in which all values are zero has risk 1: publishing a total of zero
#' reveals the value of each contributor.
#' @export
#' @family sensitive
disclosure_risk <- function(x, ...){
  UseMethod("disclosure_risk")
}

#' @rdname disclosure_risk
#' @export
disclosure_risk.sdc_raster <- function(x, risk_type = x$risk_type, ...){
  assert_sdc_raster(x)
  risk_type <- match.arg(risk_type, c("external", "internal", "discrete"))

  if (x$type == "logical" && risk_type != "discrete"){
    risk_type <- "discrete"
    message("setting risk type to 'discrete'.")
  }

  r <- x$value
  risk <-
    switch( risk_type
            , external = r$max / r$sum
            , internal = r$max / (r$sum - r$max2)
            , discrete = r$sum / r$count
  )
  names(risk) <- "disclosure risk"
  risk
}

#' @rdname disclosure_risk
#' @export
disclosure_risk.sdc_rast <- function(x, risk_type = x$risk_type, ...){
  risk <- cell_risk(cell_values(x), check_risk_type(x, risk_type))
  terra::rast(x$value, nlyrs = 1, names = "disclosure risk", vals = risk)
}

check_risk_type <- function(x, risk_type){
  risk_type <- match.arg(risk_type, c("external", "internal", "discrete"))

  if (x$type == "logical" && risk_type != "discrete"){
    risk_type <- "discrete"
    message("setting risk type to 'discrete'.")
  }
  risk_type
}

# v: data.frame with cell values
cell_risk <- function(v, risk_type){
  if (risk_type == "discrete"){
    return(v$sum / v$count)
  }
  if (is.null(v$max)){
    # protect_wavelet with check = FALSE
    return(ifelse(is.na(v$sum), NA, 0))
  }
  total <- if (risk_type == "internal") v$sum - v$max2 else v$sum
  # max can be an upper bound, so the ratio can be larger than 1
  ifelse(total <= v$max, 1, v$max / total)
}
