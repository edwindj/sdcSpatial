# Create a raster at a certain resolution

Utility function to generate a raster at a certain resolution (with
rounded coordinates).

## Usage

``` r
create_raster(x, res = 200, ...)
```

## Arguments

- x:

  geographical object (that supports extent).

- res:

  desired resolution (default 200).

- ...:

  passed through to
  [`raster::raster()`](https://rdrr.io/pkg/raster/man/raster.html)
  function.

## Value

[`raster::raster()`](https://rdrr.io/pkg/raster/man/raster.html) object
