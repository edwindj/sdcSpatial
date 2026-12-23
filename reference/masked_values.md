# Mask coordinates using random pertubation

Pertubates points with a uniform pertubation in a circle. Note that `r`
can either be one distance, of a distance per data point.

## Usage

``` r
masked_values(x, r, plot = FALSE)
```

## Arguments

- x:

  coordinates, `matrix` or `data.frame` (first two columns)

- r:

  [`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md) used to
  generate a value for the observation at hand

- plot:

  not used at the moment

## Value

data.frame `x` with (added) masked_value column

## Examples

``` r
x <- cbind(
  x = c(2.5, 3.5, 7.2, 1.5),
  y = c(6.2, 3.8, 4.4, 2.1)
)

# plotting is only useful from small datasets!

# grid masking
x_g <- mask_grid(x, r=1, plot=TRUE)


# random pertubation
set.seed(3)
x_r <- mask_random(x, r=1, plot=TRUE)


x_d <- mask_donut(x, r_min=1, r_max=2, plot=TRUE)



# \donttest{
  if (requireNamespace("FNN", quietly = TRUE)){
    # weighted random pertubation
    x_wr <- mask_weighted_random(x, k = 2, r = 4, plot=TRUE)
  }


  if ( requireNamespace("FNN", quietly = TRUE)
    && requireNamespace("sf", quietly = TRUE)
     ){
    # voronoi masking, plotting needs package `sf`
    x_vor <- mask_voronoi(x, r = 1, plot=TRUE)
  }

# }
```
