# Create kde density version of a raster

Create kde density version of a raster

## Usage

``` r
smooth_raster(x, ...)

# S3 method for class 'Raster'
smooth_raster(
  x,
  bw = raster::res(x),
  smooth_fact = 5,
  keep_resolution = TRUE,
  na.rm = TRUE,
  pad = TRUE,
  padValue = NA,
  threshold = NULL,
  type = c("Gauss", "circle", "rectangle"),
  ...
)

# S3 method for class 'SpatRaster'
smooth_raster(
  x,
  bw = terra::res(x),
  smooth_fact = 5,
  keep_resolution = TRUE,
  threshold = NULL,
  type = c("Gauss", "circle"),
  ...
)
```

## Arguments

- x:

  [terra::SpatRaster](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  or [`raster::raster()`](https://rdrr.io/pkg/raster/man/raster.html)
  object

- ...:

  passed through to
  [`raster::focal()`](https://rspatial.github.io/terra/reference/focal.html)
  for a `raster`, otherwise not used.

- bw:

  bandwidth

- smooth_fact:

  `integer`, disaggregate factor to have a better smoothing

- keep_resolution:

  `integer`, should the returned map have same resolution as `x` or keep
  the disaggregated raster resulting from `smooth_fact`?

- na.rm:

  should the `NA` value be removed from the raster?

- pad:

  should the data be padded?

- padValue:

  what should the padding value be?

- threshold:

  cells with a lower (weighted) value of this threshold will be removed.

- type:

  what is the type of smoothing (see
  [`raster::focal()`](https://rspatial.github.io/terra/reference/focal.html))

## Value

raster of the same class as `x`. For a `SpatRaster` the sum of each
layer is preserved, and empty cells count as 0.
