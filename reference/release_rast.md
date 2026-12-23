# Get a map that can be released

`release_rast` removes the sensitive cells and returns only the
requested layers, without the original records and without the largest
contributions (`max` and `max2`), which are values of individual
records.

## Usage

``` r
release_rast(x, value = "mean", ...)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) object

- value:

  `character` layers to be released: one or more of "mean", "sum" and
  "count".

- ...:

  passed on to [`remove_sensitive()`](remove_sensitive.md), e.g.
  `min_count`.

## Value

[terra::SpatRaster](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
object

## Details

`release_rast` does not protect the map in another way: use the
`protect_` functions first, to prevent that many cells are removed.

## See also

Other sensitive: [`disclosure_risk()`](disclosure_risk.md),
[`is_sensitive()`](is_sensitive.md),
[`is_sensitive_at()`](is_sensitive_at.md),
[`plot_sensitive()`](plot_sensitive.md),
[`remove_sensitive()`](remove_sensitive.md),
[`sdc_rast()`](sdc_rast.md),
[`sensitivity_score()`](sensitivity_score.md)

Other protection methods: [`protect_coarsen()`](protect_coarsen.md),
[`protect_quadtree()`](protect_quadtree.md),
[`protect_smooth()`](protect_smooth.md),
[`protect_wavelet()`](protect_wavelet.md),
[`remove_sensitive()`](remove_sensitive.md)

## Examples

``` r
unemployed <- sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 500)

# protect the map, and release the unemployment rate
unemployed |>
  protect_smooth(bw = 750) |>
  release_rast("mean")
#> class       : SpatRaster
#> size        : 26, 25, 1  (nrow, ncol, nlyr)
#> resolution  : 500, 500  (x, y)
#> extent      : 149000, 161500, 457500, 470500  (xmin, xmax, ymin, ymax)
#> coord. ref. : 
#> source(s)   : memory
#> name        :     mean
#> min value   :        0
#> max value   : 0.769947
```
