# Create a raster map with privacy awareness (deprecated)

`sdc_raster` is deprecated, because it is based on the `raster` package.
Use [`sdc_rast()`](sdc_rast.md) instead: it has the same arguments, and
the functions of this package work for both. Note that the disclosure
risk of a protected `sdc_rast` is calculated more strictly, see
[`protect_smooth()`](protect_smooth.md).

## Usage

``` r
sdc_raster(
  x,
  variable,
  r = 200,
  max_risk = 0.95,
  min_count = 10,
  risk_type = c("external", "internal", "discrete"),
  ...,
  field = variable
)
```

## Arguments

- x:

  [sp::SpatialPointsDataFrame](https://edzer.github.io/sp/reference/SpatialPoints.html),
  [sf::sf](https://r-spatial.github.io/sf/reference/sf.html) or a two
  column matrix or [data.frame](https://rdrr.io/r/base/data.frame.html)
  that is used to create a raster map.

- variable:

  name of data column or `numeric` with same length as `x` to be used
  for the data in the raster map.

- r:

  either a desired resolution or a pre-existing
  [`raster::raster()`](https://rdrr.io/pkg/raster/man/raster.html)
  object. In the first case, the crs of `x` (if present) will be used,
  in the latter the properties of the `r` will be kept.

- max_risk:

  `numeric`, the maximum_risk score
  ([`disclosure_risk`](disclosure_risk.md)) before a cell in the map is
  considered sensitive.

- min_count:

  `numeric`, a raster cell with less then `min_count` observations is
  considered sensitived.

- risk_type:

  passed on to [`disclosure_risk()`](disclosure_risk.md).

- ...:

  passed through to
  [`raster::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html)

- field:

  synonym for `variable`. If both supplied, `field` has precedence.

## Value

object of `class` "sdc_raster":

- `$value`:
  [`raster::brick()`](https://rdrr.io/pkg/raster/man/brick.html) object
  with different layers e.g. `count`, `sum`, `mean`, `scale`.

- `$max_risk`: see above.

- `$min_count`: see above. of protection operation
  [`protect_smooth()`](protect_smooth.md) or
  [`protect_quadtree()`](protect_quadtree.md).

- `$type`: data type of `variable`, either `numeric` or `logical`

- `$risk_type`, "external", "internal" or "discrete" (see
  [`disclosure_risk()`](disclosure_risk.md))

## Details

`sdc_raster` creates multiple
[`raster::raster`](https://rdrr.io/pkg/raster/man/raster.html) objects
("count", "mean", "sum") from supplied point data `x` and calculates the
sensitivity to privacy disclosure for each raster location.

A `sdc_raster` object is the vehicle that does the book keeping for
calculating sensitivity. Protection methods work upon a `sdc_raster` and
return a new `sdc_raster` in which the sensitivity is reduced. The
sensitivity of the map can be assessed with
[sensitivity_score](sensitivity_score.md),
[`plot.sdc_raster()`](plot.sdc_raster.md),
[`plot_sensitive()`](plot_sensitive.md) or `print`. Reducing the
sensitivity can be done with [`protect_smooth()`](protect_smooth.md),
[`protect_quadtree()`](protect_quadtree.md) and
[`remove_sensitive()`](remove_sensitive.md). Raster maps for `mean`,
`sum` and `count` data can be extracted from the `$value`
([`raster::brick()`](https://rdrr.io/pkg/raster/man/brick.html)).

## Examples

``` r
# \donttest{
# sdc_raster is deprecated, instead of
prod <- suppressWarnings(sdc_raster(enterprises, "production", r = 500))
print(prod)
#> numeric sdc_raster object: 
#>    resolution: 500 500 ,  max_risk: 0.95 , min_count: 10 
#>    mean sensitivity score [0,1]:  0.6432039

# use
prod <- sdc_rast(enterprises, "production", r = 500)
print(prod)
#> numeric sdc_rast object: 
#>    resolution: 500 500 ,  max_risk: 0.95 , min_count: 10 
#>    mean sensitivity score [0,1]:  0.6432039 
#>    contains 8348 original records (microdata): do not share this object, see release_rast().
# }
```
