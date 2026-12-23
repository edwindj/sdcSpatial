# terra::res is an S4 generic, so it needs S4 methods
#' @importFrom methods setOldClass setMethod
setOldClass("sdc_raster")
setOldClass("sdc_rast")

#' Resolution of a sdc_rast or sdc_raster
#'
#' @param x [sdc_rast()] or [sdc_raster()] object
#' @return `numeric` with the resolution in the x and y direction
#' @rdname res
#' @importFrom terra res
#' @exportMethod res
setMethod("res", "sdc_raster", function(x){
  raster::res(x$value)
})

#' @rdname res
setMethod("res", "sdc_rast", function(x){
  terra::res(x$value)
})
