# Mean sensitivity for raster

`sensitivity_score` calculates the fraction of cells (with a value) that
are considered sensitive according to the used
[`disclosure_risk`](disclosure_risk.md)

## Usage

``` r
sensitivity_score(x, ...)

# S3 method for class 'sdc_raster'
sensitivity_score(x, max_risk = x$max_risk, min_count = x$min_count, ...)

# S3 method for class 'sdc_rast'
sensitivity_score(x, max_risk = x$max_risk, min_count = x$min_count, ...)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md) object.

- ...:

  passed on to [`is_sensitive()`](is_sensitive.md)

- max_risk:

  a risk value higher than `max_risk` will be sensitive.

- min_count:

  a count lower than `min_count` will be sensitive. For a smoothed
  `sdc_rast` this is the number of records that contribute to a cell,
  see [`protect_smooth()`](protect_smooth.md).

## Value

`numeric`, `NaN` if there are no cells with a value.

## See also

Other sensitive: [`disclosure_risk()`](disclosure_risk.md),
[`is_sensitive()`](is_sensitive.md),
[`is_sensitive_at()`](is_sensitive_at.md),
[`plot_sensitive()`](plot_sensitive.md),
[`release_rast()`](release_rast.md),
[`remove_sensitive()`](remove_sensitive.md), [`sdc_rast()`](sdc_rast.md)

## Examples

``` r
# \donttest{
consumption <- sdc_rast(dwellings[c("x", "y")], dwellings$consumption, r = 500)

sensitivity_score(consumption)
#> [1] 0.4207188
# same as
print(consumption)
#> numeric sdc_rast object: 
#>    resolution: 500 500 ,  max_risk: 0.95 , min_count: 10 
#>    mean sensitivity score [0,1]:  0.4207188 
#>    contains 90603 original records (microdata): do not share this object, see release_rast().

# change the rules! A higher norm generates more sensitive cells
sensitivity_score(consumption, min_count = 20)
#> [1] 0.5116279
# }
```
