# Calculates the layers of a sdc_rast.
# data: data.table with value and cell, r: SpatRaster that defines the grid
#' @importFrom data.table .N
rasterize_points <- function(data, r){
  # columns of data, prevents a note of R CMD check
  cell <- value <- NULL

  # sorted, so the first two values of a cell are its largest contributions
  d <- data[order(cell, -value), c("cell", "value")]
  d <- d[,
    list(
      sum   = sum(as.numeric(value)),
      count = as.numeric(.N),
      max   = as.numeric(value[1L]),
      max2  = as.numeric(value[2L])
    ),
    by = "cell"
  ]
  d$mean <- d$sum / d$count
  # just one contribution
  d$max2[is.na(d$max2)] <- 0

  layers <- c("sum", "count", "mean")
  if (is.numeric(data$value)){
    # needed for disclosure risk
    layers <- c(layers, "max", "max2")
  }

  m <- matrix(
    NA_real_,
    nrow = terra::ncell(r),
    ncol = length(layers) + 1,
    dimnames = list(NULL, c(layers, "scale"))
  )
  m[d$cell, layers] <- as.matrix(d[, layers, with = FALSE])
  m[, "scale"] <- 1

  terra::rast(r, nlyrs = ncol(m), names = colnames(m), vals = m)
}
