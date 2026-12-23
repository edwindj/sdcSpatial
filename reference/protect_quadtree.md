# Protect a raster with a quadtree method.

`protect_quadtree` reduces sensitivy by aggregating sensisitve cells
with its three neighbors, and does this recursively until no sensitive
cells are left or when the maximum zoom levels has been reached.

## Usage

``` r
protect_quadtree(x, ...)

# S3 method for class 'sdc_raster'
protect_quadtree(x, max_zoom = Inf, ...)

# S3 method for class 'sdc_rast'
protect_quadtree(
  x,
  max_zoom = Inf,
  max_risk = x$max_risk,
  min_count = x$min_count,
  risk_type = x$risk_type,
  ...
)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md) object
  to be protected.

- ...:

  for a `sdc_raster` passed on to [`is_sensitive()`](is_sensitive.md),
  otherwise not used.

- max_zoom:

  `numeric`, restricts the number of zoom steps and thereby the max
  resolution for the blocks. Each step will zoom with a factor of 2 in x
  and y so the max resolution = resolution \* 2^max_zoom.

- max_risk:

  a risk value higher than `max_risk` will be sensitive.

- min_count:

  a count lower than `min_count` will be sensitive. For a smoothed
  `sdc_rast` this is the number of records that contribute to a cell,
  see [`protect_smooth()`](protect_smooth.md).

- risk_type:

  what kind of measure should be used (see details).

## Value

object of the same class as `x`, in which sensitive cells have been
recursively aggregated until not sensitive or when max_zoom has been
reached. For a `sdc_rast` layer `zoom` contains the zoom step of each
cell.

## Details

This implementation generalizes the method as described by Suñé et al.,
in which there is no risk function, and only a `min_count` to determine
sensitivity. Furthermore the method the article only handles count data
(`x$value$count`), not mean or summed values. Currently the translation
feature of the article is not (yet) implemented, for the original method
does not take the `disclosure_risk` into account.

## References

Suñé, E., Rovira, C., Ibáñez, D., Farré, M. (2017). Statistical
disclosure control on visualising geocoded population data using a
structure in quadtrees, NTTS 2017

## See also

Other protection methods: [`protect_coarsen()`](protect_coarsen.md),
[`protect_smooth()`](protect_smooth.md),
[`protect_wavelet()`](protect_wavelet.md),
[`release_rast()`](release_rast.md),
[`remove_sensitive()`](remove_sensitive.md)

## Examples

``` r
# \donttest{
fined <- sdc_rast(enterprises, "fined", r = 200, min_count = 5)
plot(fined)


fined_qt <- protect_quadtree(fined)
plot(fined_qt)

sensitivity_score(fined_qt)
#> [1] 0

# blocks of at most 2^2 = 4 cells wide
protect_quadtree(fined, max_zoom = 2)
#> logical sdc_rast object: 
#>    resolution: 200 200 ,  max_risk: 0.95 , min_count: 5 
#>    mean sensitivity score [0,1]:  0.1993031 
#>    contains 8348 original records (microdata): do not share this object, see release_rast().
# }
```
