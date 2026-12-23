# Protect a raster by smoothing

`protect_smooth` reduces the sensitivity by applying a Gaussian
smoother, making the values less localized.

## Usage

``` r
protect_smooth(x, ...)

# S3 method for class 'sdc_raster'
protect_smooth(x, bw = raster::res(x$value), ...)

# S3 method for class 'sdc_rast'
protect_smooth(
  x,
  bw = terra::res(x$value),
  smooth_fact = 5,
  keep_resolution = TRUE,
  weighted = FALSE,
  ...
)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md) object
  to be protected.

- ...:

  for a `sdc_raster` passed on to [`smooth_raster()`](smooth_raster.md),
  otherwise not used.

- bw:

  bandwidth: standard deviation of the kernel, in the units of the map.

- smooth_fact:

  `integer`, only used for `keep_resolution = FALSE`: the cells of the
  result are `smooth_fact` times smaller in both directions.

- keep_resolution:

  `logical`, should the result have the same resolution as `x`?

- weighted:

  `logical`, how to count the records that contribute to a cell
  (`sdc_rast` only): `FALSE` counts each record as 1, `TRUE` counts it
  as its kernel weight divided by the weight in the center of the
  kernel. The latter is stricter.

## Value

object of the same class as `x`.

## Details

The sensitivity of a raster can be decreased by applying a kernel
density smoother as argued by de Jonge et al. (2016) and de Wolf et al.
(2018). Smoothing spatially spreads localized values, reducing the risk
for location disclosure. Note that smoothing often visually enhances
detection of spatial patterns. The kernel applied is a Gaussian kernel
with a bandwidth `bw` supplied by the user. The smoother acts upon the
`x$value$count` and `x$value$sum` from which a new `x$value$mean` is
derived.

For a `sdc_rast` the total `sum` and `count` of the map are preserved,
also near the border. The disclosure risk is calculated from the largest
contributions to a smoothed cell, and `min_count` is compared with the
number of records that contribute to it (layer `contributors`): the
records within the kernel, which ends at 3 times the bandwidth in the x
and y direction. This is stricter than for a `sdc_raster`, for which
`min_count` has hardly any effect after smoothing.

The weight of a record decreases with its distance. A cell can thus have
enough contributors, while just a few of them determine its value. Use
`weighted = TRUE` to take this into account, especially for a logical
variable, for which there is no check on dominance.

For a `sdc_rast` the calculations use multiple threads, see
[`RcppParallel::setThreadOptions()`](https://rdrr.io/pkg/RcppParallel/man/setThreadOptions.html)
to limit the number.

## References

de Jonge, E., & de Wolf, P. P. (2016, September). Spatial smoothing and
statistical disclosure control. In International Conference on Privacy
in Statistical Databases (pp. 107-117). Springer, Cham.

de Wolf, P. P., & de Jonge, E. (2018, September). Safely Plotting
Continuous Variables on a Map. In International Conference on Privacy in
Statistical Databases (pp. 347-359). Springer, Cham.

## See also

Other protection methods: [`protect_coarsen()`](protect_coarsen.md),
[`protect_quadtree()`](protect_quadtree.md),
[`protect_wavelet()`](protect_wavelet.md),
[`release_rast()`](release_rast.md),
[`remove_sensitive()`](remove_sensitive.md)

## Examples

``` r
# \donttest{
library(sdcSpatial)

# create a sdc_rast from point data, with a resolution of 200m
production <- sdc_rast(enterprises, "production", r = 200, min_count = 3)
print(production)
#> numeric sdc_rast object: 
#>    resolution: 200 200 ,  max_risk: 0.95 , min_count: 3 
#>    mean sensitivity score [0,1]:  0.6328234 
#>    contains 8348 original records (microdata): do not share this object, see release_rast().

# show which raster cells are sensitive
plot(production)


# but we can also retrieve directly the raster
sensitive <- is_sensitive(production)

# what is the sensitivity fraction?
sensitivity_score(production)
#> [1] 0.6328234

# let's smooth to reduce the sensitivity
smoothed <- protect_smooth(production, bw = 400)
plot(smoothed)


# let's smooth to reduce the sensitivity, with higher resolution
smoothed <- protect_smooth(production, bw = 400, smooth_fact = 4, keep_resolution = FALSE)
plot(smoothed)


# what is the sensitivity fraction?
sensitivity_score(smoothed)
#> [1] 0.003305947

# let's communicate! This removes the remaining sensitive cells and the original data
safe <- release_rast(smoothed, c("mean", "sum"))

# and create a contour plot
terra::contour(safe$mean, filled = TRUE, nlevels = 6, main = "Mean production")

terra::contour(
  safe$sum,
  filled = TRUE,
  nlevels = 11,
  col = hcl.colors(11, rev = TRUE),
  main = "Total production"
)

# }
```
