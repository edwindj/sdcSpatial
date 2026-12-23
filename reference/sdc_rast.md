# Create a raster map with privacy awareness, based on terra

`sdc_rast` creates a raster map with several layers ("sum", "count",
"mean") from point data `x`, and keeps the information needed to
calculate the sensitivity to privacy disclosure for each raster cell. It
is the successor of [`sdc_raster()`](sdc_raster.md) and builds on
[terra::SpatRaster](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
objects.

## Usage

``` r
sdc_rast(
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

  point data:
  [terra::SpatVector](https://rspatial.github.io/terra/reference/SpatVector-class.html),
  `sf`, `SpatialPointsDataFrame`, or a `data.frame` or `matrix` with
  coordinates. The coordinates of a `data.frame` or `matrix` are its
  columns `x` and `y`, or the first two columns if these do not exist.

- variable:

  name of a data column, or a `numeric` or `logical` with a value for
  each point in `x`. Negative values are not allowed.

- r:

  either the desired resolution or an existing
  [terra::SpatRaster](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  (or [`raster::raster()`](https://rdrr.io/pkg/raster/man/raster.html))
  object. In the first case the crs of `x` (if present) is used, in the
  latter the extent, resolution and crs of `r`.

- max_risk:

  `numeric`, a cell with a higher
  [`disclosure_risk()`](disclosure_risk.md) is considered sensitive.

- min_count:

  `numeric`, a cell with less than `min_count` observations is
  considered sensitive.

- risk_type:

  "external", "internal" or "discrete", see
  [`disclosure_risk()`](disclosure_risk.md). A `logical` variable always
  has the risk type "discrete".

- ...:

  not used at the moment

- field:

  synonym for `variable`. If both are supplied, `field` has precedence.

## Value

object of `class` "sdc_rast":

- `$value`:
  [terra::SpatRaster](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
  with layers `sum`, `count`, `mean`, `scale` and for a numeric variable
  also `max` and `max2`, the two largest contributions.
  [`protect_smooth()`](protect_smooth.md) and
  [`protect_wavelet()`](protect_wavelet.md) add `contributors`,
  [`protect_quadtree()`](protect_quadtree.md) adds `zoom`.

- `$data`:
  [`data.table::data.table()`](https://rdrr.io/pkg/data.table/man/data.table.html)
  with the columns `x`, `y`, `value` and `cell`, the cell number in
  `$value`. Points with missing data or outside of the raster are left
  out.

- `$max_risk`, `$min_count`, `$risk_type`: see above.

- `$type`: data type of `variable`, either "numeric" or "logical".

## Details

Different from a `sdc_raster`, a `sdc_rast` object also contains the
original points and values, which are needed to calculate the disclosure
risk after protection.

## Microdata

A `sdc_rast` object contains the original records (`$data`), also when
it has been protected. Do not share or publish the object itself, but
the result of [`release_rast()`](release_rast.md).

## Saving

A `sdc_rast` contains a pointer to memory, so
[`saveRDS()`](https://rdrr.io/r/base/readRDS.html) and
[`save()`](https://rdrr.io/r/base/save.html) do not work directly: use
[wrap()](wrap.md) first.

## See also

Other sensitive: [`disclosure_risk()`](disclosure_risk.md),
[`is_sensitive()`](is_sensitive.md),
[`is_sensitive_at()`](is_sensitive_at.md),
[`plot_sensitive()`](plot_sensitive.md),
[`release_rast()`](release_rast.md),
[`remove_sensitive()`](remove_sensitive.md),
[`sensitivity_score()`](sensitivity_score.md)

## Examples

``` r
unemployed <- sdc_rast(
  dwellings[c("x", "y")],
  dwellings$unemployed,
  r = 500,
  min_count = 10
)
print(unemployed)
#> logical sdc_rast object: 
#>    resolution: 500 500 ,  max_risk: 0.95 , min_count: 10 
#>    mean sensitivity score [0,1]:  0.4249471 
#>    contains 90603 original records (microdata): do not share this object, see release_rast().

# the raster layers
unemployed$value
#> class       : SpatRaster
#> size        : 26, 25, 4  (nrow, ncol, nlyr)
#> resolution  : 500, 500  (x, y)
#> extent      : 149000, 161500, 457500, 470500  (xmin, xmax, ymin, ymax)
#> coord. ref. : 
#> source(s)   : memory
#> names       : sum, count, mean, scale
#> min values  :   0,     1,    0,     1
#> max values  : 587,  1494,    1,     1

# \donttest{
# other types of point data also work
production <- sdc_rast(enterprises, "production", r = 500)
terra::plot(production$value$mean)

# }
```
