# Remove sensitive cells from raster

`remove_sensitive` removes sensitive cells from a
[`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md). The
sensitive cells, as found by [`is_sensitive()`](is_sensitive.md) are set
to NA.

## Usage

``` r
remove_sensitive(x, ...)

# S3 method for class 'sdc_raster'
remove_sensitive(x, max_risk = x$max_risk, min_count = x$min_count, ...)

# S3 method for class 'sdc_rast'
remove_sensitive(x, max_risk = x$max_risk, min_count = x$min_count, ...)

mask_sensitive(x, ...)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md) object.

- ...:

  passed on to [`is_sensitive()`](is_sensitive.md).

- max_risk:

  a risk value higher than `max_risk` will be sensitive.

- min_count:

  a count lower than `min_count` will be sensitive. For a smoothed
  `sdc_rast` this is the number of records that contribute to a cell,
  see [`protect_smooth()`](protect_smooth.md).

## Value

object of the same class as `x` with sensitive cells set to `NA`.

## Details

Removing sensitive cells is a protection method, which often is useful
to finalize map protection after other protection methods have been
applied. `mask_sensitive` and `remove_sensitive` are synonyms, to
accommodate both experienced `raster` users as well as sdc users.

For a `sdc_rast` only the cells are removed, the original records are
still in the object: use [`release_rast()`](release_rast.md) to get a
map that can be shared. Protection steps after `remove_sensitive` do not
use the records of the removed cells.

## See also

Other sensitive: [`disclosure_risk()`](disclosure_risk.md),
[`is_sensitive()`](is_sensitive.md),
[`is_sensitive_at()`](is_sensitive_at.md),
[`plot_sensitive()`](plot_sensitive.md),
[`release_rast()`](release_rast.md), [`sdc_rast()`](sdc_rast.md),
[`sensitivity_score()`](sensitivity_score.md)

Other protection methods: [`protect_coarsen()`](protect_coarsen.md),
[`protect_quadtree()`](protect_quadtree.md),
[`protect_smooth()`](protect_smooth.md),
[`protect_wavelet()`](protect_wavelet.md),
[`release_rast()`](release_rast.md)

## Examples

``` r
# \donttest{
unemployed <- sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 200)

# plot the normally rastered data
plot(unemployed, range = c(0, 1))

plot_sensitive(unemployed)


unemployed_safe <- remove_sensitive(unemployed)
plot_sensitive(unemployed_safe, range = c(0, 1))

print(unemployed_safe)
#> logical sdc_rast object: 
#>    resolution: 200 200 ,  max_risk: 0.95 , min_count: 10 
#>    mean sensitivity score [0,1]:  0 
#>    contains 90603 original records (microdata): do not share this object, see release_rast().
# }
```
