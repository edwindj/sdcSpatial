# Plot the sensitive cells

Plots the sensitive cells of a `sdc_rast` or `sdc_raster`. The sensitive
cells are plotted in red. The sensitive cells are determined using
[`is_sensitive`](is_sensitive.md).

## Usage

``` r
plot_sensitive(x, ...)

# S3 method for class 'sdc_raster'
plot_sensitive(x, value = "mean", main = "sensitive", col, ...)

# S3 method for class 'sdc_rast'
plot_sensitive(x, value = "mean", main = "sensitive", col = Blues10, ...)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md) object

- ...:

  passed on to the plot method of `x`.

- value:

  [character](https://rdrr.io/r/base/character.html) which value layer
  to be used for values, e.g. "sum", "count", "mean" (default).

- main:

  [character](https://rdrr.io/r/base/character.html) title of map.

- col:

  color palette to be used, passed on to
  [`raster::plot()`](https://rdrr.io/r/base/plot.html).

## Value

raster with the sensitive cells (invisible), see
[`is_sensitive()`](is_sensitive.md).

## See also

Other plotting: [`plot.sdc_raster()`](plot.sdc_raster.md)

Other sensitive: [`disclosure_risk()`](disclosure_risk.md),
[`is_sensitive()`](is_sensitive.md),
[`is_sensitive_at()`](is_sensitive_at.md),
[`release_rast()`](release_rast.md),
[`remove_sensitive()`](remove_sensitive.md),
[`sdc_rast()`](sdc_rast.md),
[`sensitivity_score()`](sensitivity_score.md)
