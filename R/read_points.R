# Reads the coordinates, values and crs from the supported types of point data.
# Returns a list with a data.table (x, y, value) and the crs.
read_points <- function(x, field){
  p <- read_coords(x)
  x <- p$attributes
  xy <- p$xy

  value <- field
  if (is.character(field)){
    if (length(field) != 1 || !field %in% names(x)){
      stop("'variable' is not a column of 'x'.", call. = FALSE)
    }
    value <- x[[field]]
  }

  if (!is.numeric(value) && !is.logical(value)){
    stop("'variable' is not a numeric or logical.", call. = FALSE)
  }
  if (length(value) != nrow(xy)){
    stop("'variable' must have a value for each point in 'x'.", call. = FALSE)
  }
  if (any(value < 0, na.rm = TRUE)){
    stop(
      "'variable' contains negative values, for which the disclosure risk is not defined.",
      call. = FALSE
    )
  }
  if (any(is.infinite(value))){
    stop("'variable' contains infinite values.", call. = FALSE)
  }

  data <- data.table::data.table(
    x = as.numeric(xy[[1]]),
    y = as.numeric(xy[[2]]),
    value = value
  )

  ok <- is.finite(data$x) & is.finite(data$y) & !is.na(data$value)
  if (!any(ok)){
    stop("'x' contains no points with a value.", call. = FALSE)
  }
  if (!all(ok)){
    message(sum(!ok), " record(s) with missing data were removed.")
    data <- data[ok, ]
  }
  list(data = data, crs = p$crs)
}

# Reads the coordinates (data.frame), attributes and crs of point data.
read_coords <- function(x){
  crs <- ""

  if (inherits(x, "sf") || is(x, "SpatialPoints")){
    x <- terra::vect(x)
  }

  if (is(x, "SpatVector")){
    if (!terra::is.points(x)){
      stop("'x' must contain points.", call. = FALSE)
    }
    crs <- terra::crs(x)
    xy <- as.data.frame(terra::crds(x))
    x <- terra::values(x)
    if (nrow(xy) != nrow(x) && ncol(x) > 0){
      stop("'x' must have one point per record.", call. = FALSE)
    }
  } else if (is.data.frame(x) || is.matrix(x)){
    x <- as.data.frame(x)
    if (ncol(x) < 2){
      stop("'x' must have at least two columns.", call. = FALSE)
    }
    xy <- if (all(c("x", "y") %in% names(x))) x[c("x", "y")] else x[1:2]
    if (!all(vapply(xy, is.numeric, logical(1)))){
      stop("the coordinates of 'x' must be numeric.", call. = FALSE)
    }
  } else {
    stop("'x' must be a data.frame, matrix, or a spatial points object.", call. = FALSE)
  }

  list(xy = xy, attributes = x, crs = crs)
}
