#' Plot a sdc_rast or sdc_raster object
#'
#' Plot an object together with its sensitivity.
#'
#' When `sensitive` is set to `TRUE`, a side-by-side plot will be made of
#' the `value` and its `sensitivity`.
#'
#' @param x [sdc_rast()] or [sdc_raster()] object to be plotted
#' @param value `character` which value layer to be used for plotting, e.g. "sum", "count", "mean" (default).
#' @param sensitive `logical` show the sensitivity in the plot?
#' @param col color palette to be used, passed on to [raster::plot()].
#' @param ... passed on to [terra::plot()] or [raster::plot()]
#' @param main title of plot
#' @family plotting
#' @export
#' @importFrom graphics par
plot.sdc_raster <- function( x
                           , value = "mean"
                           , sensitive = TRUE
                           , ...
                           , main = paste(substitute(x))
                           , col                           ){
  # TODO improve argument handling setting main etc.
  #main <- paste0(main)
  if (missing(col)){
    col <- Blues10
  }

  if (isTRUE(sensitive)){
    old_par <- par(mfrow=c(1,2))
    on.exit(par(old_par))
  }

  r <- x$value[[value]]
  raster::plot(r, ..., main=main, col = col)

  if (isTRUE(sensitive)){
    plot_sensitive(x, value = value, col = col, ...)
  }
}

#' @rdname plot.sdc_raster
#' @export
plot.sdc_rast <- function(
  x,
  value = "mean",
  sensitive = TRUE,
  ...,
  main = deparse1(substitute(x)),
  col = Blues10
){
  # evaluate the title before x is used
  force(main)

  if (isTRUE(sensitive)){
    old_par <- par(mfrow = c(1, 2))
    on.exit(par(old_par))
  }

  terra::plot(x$value[[value]], ..., main = main, col = col)

  if (isTRUE(sensitive)){
    plot_sensitive(x, value = value, col = col, ...)
  }
  invisible(x)
}

#' Plot the sensitive cells
#'
#' Plots the sensitive cells of a `sdc_rast` or `sdc_raster`. The sensitive cells are
#' plotted in red. The sensitive cells are determined using [`is_sensitive`].
#'
#' @param x [sdc_rast()] or [sdc_raster()] object
#' @param value [character] which value layer to be used for values,
#'  e.g. "sum", "count", "mean" (default).
#' @param main [character] title of map.
#' @param col color palette to be used, passed on to [raster::plot()].
#' @param ... passed on to the plot method of `x`.
#' @return raster with the sensitive cells (invisible), see [is_sensitive()].
#' @export
#' @family plotting
#' @family sensitive
plot_sensitive <- function(x, ...){
  UseMethod("plot_sensitive")
}

#' @rdname plot_sensitive
#' @export
plot_sensitive.sdc_raster <- function(x, value = "mean", main = "sensitive", col, ...){
  assert_sdc_raster(x)

  if (missing(col)){
    col <- Blues10
  }

  plot.sdc_raster( x, value = value, main = main, sensitive = FALSE
                 , ..., col.main="red", col = col,
                 )
  sens <- is_sensitive(x)
  raster::colortable(sens) <- c("transparent", "red")
  raster::plot(sens, add = TRUE, ...)
  invisible(sens)
}

#' @rdname plot_sensitive
#' @export
plot_sensitive.sdc_rast <- function(
  x,
  value = "mean",
  main = "sensitive",
  col = Blues10,
  ...
){
  plot(x, value = value, sensitive = FALSE, main = main, col = col, ..., col.main = "red")
  sensitive <- is_sensitive(x)
  if (any(terra::values(sensitive) == 1, na.rm = TRUE)){
    red <- terra::ifel(sensitive, 1, NA)
    terra::plot(red, add = TRUE, col = "red", legend = FALSE)
  }
  invisible(sensitive)
}

# generated with
# Blues10 <- hcl.colors(10, "Blues", rev = TRUE)
Blues10 <- c("#F4FAFE", "#E1F0F8", "#C8DFEE", "#ACCCE4"
            , "#8FB7D9", "#709FCD",  "#5087C1", "#316DB3"
            , "#305292", "#273871"
            )
