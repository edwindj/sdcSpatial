# Create a SpatRaster at a certain resolution

Utility function to generate a raster at a certain resolution, of which
the extent is rounded to a multiple of the resolution.

## Usage

``` r
create_rast(xy, res = 200, crs = "")
```

## Arguments

- xy:

  `data.frame` with columns `x` and `y`

- res:

  desired resolution (default 200), one number or one for `x` and `y`
  each.

- crs:

  coordinate reference system

## Value

[terra::SpatRaster](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
object without values
