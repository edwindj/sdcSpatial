# Calculate the sensitivity at x,y locations.

Calculate the sensitivity at x,y locations. A typical use is to
calculate the sensitivity for each of the locations `x` was created with
(see example).

## Usage

``` r
is_sensitive_at(x, xy, ...)

# S3 method for class 'sdc_raster'
is_sensitive_at(x, xy, ...)

# S3 method for class 'sdc_rast'
is_sensitive_at(x, xy, ...)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md) object

- xy:

  matrix of x and y coordinates, or a spatial points object, see
  [`sdc_rast()`](sdc_rast.md).

- ...:

  passed on to [`is_sensitive()`](is_sensitive.md)

## Value

`logical` vector with the sensitivity at each point.

## See also

Other sensitive: [`disclosure_risk()`](disclosure_risk.md),
[`is_sensitive()`](is_sensitive.md),
[`plot_sensitive()`](plot_sensitive.md),
[`release_rast()`](release_rast.md),
[`remove_sensitive()`](remove_sensitive.md),
[`sdc_rast()`](sdc_rast.md),
[`sensitivity_score()`](sensitivity_score.md)

## Examples

``` r
# \donttest{
production <- sdc_rast(enterprises, "production")

# add the sensitive variable to original data set.
enterprises$sensitive <- is_sensitive_at(production, enterprises)

# which part of the enterprises is at a sensitive location?
mean(enterprises$sensitive)
#> [1] 0.3194777
# }
```
