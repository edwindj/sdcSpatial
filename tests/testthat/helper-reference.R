# Condenses the layers of a sdc_raster into numbers that change when a value
# or the position of a value changes.
condense <- function(name, x){
  v <- raster::values(x$value)
  data.frame(
    case   = name,
    layer  = colnames(v),
    n      = unname(colSums(!is.na(v))),
    sum    = unname(colSums(v, na.rm = TRUE)),
    max    = unname(apply(v, 2, max, na.rm = TRUE)),
    moment = unname(colSums(v * seq_len(nrow(v)) / nrow(v), na.rm = TRUE)),
    score  = sensitivity_score(x)
  )
}

# These results are frozen: sdc_raster is deprecated, its results should not change.
reference_table <- function(){
  prod  <- legacy_raster(enterprises, "production", r = 500, min_count = 5)
  fined <- legacy_raster(enterprises, "fined", r = 500, min_count = 5)

  l <- list(
    numeric          = prod,
    logical          = fined,
    numeric_smooth   = protect_smooth(prod, bw = 1000),
    logical_smooth   = protect_smooth(fined, bw = 1000),
    finer_smooth     = protect_smooth(prod, bw = 1000, keep_resolution = FALSE),
    neighborhood     = protect_neighborhood(prod, radius = 1000),
    remove           = remove_sensitive(prod),
    logical_quadtree = protect_quadtree(fined),
    logical_coarsen  = aggregate(fined, fact = 2)
  )
  do.call(rbind, Map(condense, names(l), l, USE.NAMES = FALSE))
}
