# Return raster with sensitive locations.

Create a binary raster with sensitive locations.

## Usage

``` r
is_sensitive(x, ...)

# S3 method for class 'sdc_raster'
is_sensitive(
  x,
  max_risk = x$max_risk,
  min_count = x$min_count,
  risk_type = x$risk_type,
  ...
)

# S3 method for class 'sdc_rast'
is_sensitive(
  x,
  max_risk = x$max_risk,
  min_count = x$min_count,
  risk_type = x$risk_type,
  ...
)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md) object.

- ...:

  not used at the moment

- max_risk:

  a risk value higher than `max_risk` will be sensitive.

- min_count:

  a count lower than `min_count` will be sensitive. For a smoothed
  `sdc_rast` this is the number of records that contribute to a cell,
  see [`protect_smooth()`](protect_smooth.md).

- risk_type:

  what kind of measure should be used (see details).

## Value

logical raster, `NA` for empty cells:
[terra::SpatRaster](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
for a `sdc_rast`,
[`raster::raster()`](https://rdrr.io/pkg/raster/man/raster.html) for a
`sdc_raster`.

## Details

By default the risk settings are taken from `x`, but they can be
overriden.

Different risk functions can be used:

- external (numeric variable), calculates how much the largest value
  comprises the total sum

- internal (numeric variable), calculates how much the largest value
  comprises the sum without the second largest value

- discrete (logical variable), calculates the fraction of sensitive
  values.

## See also

Other sensitive: [`disclosure_risk()`](disclosure_risk.md),
[`is_sensitive_at()`](is_sensitive_at.md),
[`plot_sensitive()`](plot_sensitive.md),
[`release_rast()`](release_rast.md),
[`remove_sensitive()`](remove_sensitive.md),
[`sdc_rast()`](sdc_rast.md),
[`sensitivity_score()`](sensitivity_score.md)

## Examples

``` r
# \donttest{
# create a 1km grid
unemployed <- sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 1e3)
print(unemployed)
#> logical sdc_rast object: 
#>    resolution: 1000 1000 ,  max_risk: 0.95 , min_count: 10 
#>    mean sensitivity score [0,1]:  0.2767296 
#>    contains 90603 original records (microdata): do not share this object, see release_rast().

# retrieve the sensitive cells
is_sensitive(unemployed)
#> class       : SpatRaster
#> size        : 14, 13, 1  (nrow, ncol, nlyr)
#> resolution  : 1000, 1000  (x, y)
#> extent      : 149000, 162000, 457000, 471000  (xmin, xmax, ymin, ymax)
#> coord. ref. : 
#> source(s)   : memory
#> name        : sensitive
#> min value   :     FALSE
#> max value   :      TRUE

# with a different norm
is_sensitive(unemployed, min_count = 20)
#> class       : SpatRaster
#> size        : 14, 13, 1  (nrow, ncol, nlyr)
#> resolution  : 1000, 1000  (x, y)
#> extent      : 149000, 162000, 457000, 471000  (xmin, xmax, ymin, ymax)
#> coord. ref. : 
#> source(s)   : memory
#> name        : sensitive
#> min value   :     FALSE
#> max value   :      TRUE
# }
```
