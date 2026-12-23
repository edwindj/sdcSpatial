# Protect a raster by using larger cells

`protect_coarsen` reduces the sensitivity by aggregating all cells into
larger cells. The method for `aggregate` does the same.

## Usage

``` r
protect_coarsen(x, fact = 2, ...)

# S3 method for class 'sdc_raster'
protect_coarsen(x, fact = 2, ...)

# S3 method for class 'sdc_rast'
protect_coarsen(x, fact = 2, ...)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md) object
  to be protected.

- fact:

  `integer`, number of cells that are combined in the x and y direction.

- ...:

  passed on to `aggregate`

## Value

object of the same class as `x`, with a lower resolution.

## See also

Other protection methods: [`protect_quadtree()`](protect_quadtree.md),
[`protect_smooth()`](protect_smooth.md),
[`protect_wavelet()`](protect_wavelet.md),
[`release_rast()`](release_rast.md),
[`remove_sensitive()`](remove_sensitive.md)

## Examples

``` r
unemployed <- sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 250)
sensitivity_score(unemployed)
#> [1] 0.4629338

coarse <- protect_coarsen(unemployed, fact = 2)
sensitivity_score(coarse)
#> [1] 0.4218415
```
