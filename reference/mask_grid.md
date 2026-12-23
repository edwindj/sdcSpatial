# Mask coordinates using a grid

Pertubates coordinates by rounding coordinates to grid coordinates

## Usage

``` r
mask_grid(x, r, plot = FALSE)
```

## Arguments

- x:

  coordinates

- r:

  grid resolution, or a `SpatRaster` or `Raster` object from which the
  resolution is taken

- plot:

  if `TRUE` the points (black) and the pertubation (red) will be plotted

## See also

Other point pertubation: [`mask_random()`](mask_random.md),
[`mask_voronoi()`](mask_voronoi.md),
[`mask_weighted_random()`](mask_weighted_random.md)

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
