# sdcSpatial

*Publishing a raster density map can reveal sensitive values*.
`sdcSpatial` is an opensource R package for creating spatial density
(raster) maps from point data while protecting the privacy of individual
observations.

`sdcSpatial` offers a `sdc_rast` class, based on
[terra](https://cran.r-project.org/package=terra), that allows to:

- find out which locations are considered sensitive / unsafe for
  publishing: `plot_sensitive`, `is_sensitive`, `sensitivity_score`.
- apply protection methods that reduce sensitivity and enhance spatial
  patterns: `protect_smooth`, `protect_quadtree`, `protect_wavelet`,
  `protect_neighborhood`, `protect_coarsen`.
- remove sensitive locations: `remove_sensitive`.
- get the relative as well as absolute densities that are safe to
  publish: `release_rast`. These are `terra` rasters that can be used
  with visualisation packages, such as `tmap` and `leaflet`.

The class `sdc_raster` of earlier versions is based on the `raster`
package. It still works, but is deprecated: replace
[`sdc_raster()`](reference/sdc_raster.md) by
[`sdc_rast()`](reference/sdc_rast.md), which has the same arguments.

## Installation

``` r

install.packages("sdcSpatial")
```

To install the current development version of `sdcSpatial` with
`devtools`

``` r

remotes::install_github("edwindj/sdcSpatial")
```

## Example

``` r

library(sdcSpatial)

# create a sdc_rast from point data, with a resolution of 200m
production <- sdc_rast(enterprises, "production", r = 200, min_count = 3)
#> Loading required namespace: sp
print(production)
#> numeric sdc_rast object: 
#>    resolution: 200 200 ,  max_risk: 0.95 , min_count: 3 
#>    mean sensitivity score [0,1]:  0.6328234 
#>    contains 8348 original records (microdata): do not share this object, see release_rast().

# show which raster cells are sensitive
plot(production)
```

![](reference/figures/README-example-1.png)

``` r

# but we can also retrieve directly the raster
sensitive <- is_sensitive(production)


``` r

# what is the sensitivy fraction?
||||||| 33a6c46
<img src="man/figures/README-example-2.png" width="100%" />

``` r
# what is the sensitivy fraction?
=======
# what is the sensitivity fraction?
>>>>>>> rcpparma
sensitivity_score(production)
#> [1] 0.6328234

# let's smooth to reduce the sensitivity
smoothed <- protect_smooth(production, bw = 400)
plot(smoothed)
```

![](reference/figures/README-example-2.png)

``` r


# let's smooth to reduce the sensitivity, with higher resolution
smoothed <- protect_smooth(production, bw = 400, smooth_fact = 4, keep_resolution = FALSE)
plot(smoothed)
```

![](reference/figures/README-example-3.png)

``` r

<<<<<<< HEAD
# what is the sensitivy fraction?
||||||| 33a6c46
# what is the sensitivy fraction?
=======
# what is the sensitivity fraction?
>>>>>>> rcpparma
sensitivity_score(smoothed)
#> [1] 0.003305947

<<<<<<< HEAD
# let's remove the sensitive data.
smoothed_safe <- remove_sensitive(smoothed, min_count = 3)
plot(smoothed_safe)
```

![](reference/figures/README-example-5.png)

``` r

# let's communicate!
production_mean <- mean(smoothed_safe)
production_total <- sum(smoothed_safe)
||||||| 33a6c46
# let's remove the sensitive data.
smoothed_safe <- remove_sensitive(smoothed, min_count = 3)
plot(smoothed_safe)
```

![](reference/figures/README-example-5.png)

``` r
# let's communicate!
production_mean <- mean(smoothed_safe)
production_total <- sum(smoothed_safe)
=======
# let's communicate! This removes the remaining sensitive cells and the original data
safe <- release_rast(smoothed, c("mean", "sum"))
>>>>>>> rcpparma

# and create a contour plot
terra::contour(safe$mean, filled = TRUE, nlevels = 6, main = "Mean production")
```

![](reference/figures/README-example-4.png)

``` r
<<<<<<< HEAD


# generated with R 3.6 >=
#col <- hcl.colors(11, rev=TRUE)
col <- c("#FDE333", "#C2DE34", "#7ED357", "#00C475", "#00B28A", "#009B95"
        ,  "#008298", "#006791", "#274983", "#44286E", "#4B0055"
        )
raster::filledContour(production_total, nlevels = 11
             , col = col
             , main="Total production")
||||||| 33a6c46

# generated with R 3.6 >=
#col <- hcl.colors(11, rev=TRUE)
col <- c("#FDE333", "#C2DE34", "#7ED357", "#00C475", "#00B28A", "#009B95"
        ,  "#008298", "#006791", "#274983", "#44286E", "#4B0055"
        )
raster::filledContour(production_total, nlevels = 11
             , col = col
             , main="Total production")
=======
terra::contour(
  safe$sum,
  filled = TRUE,
  nlevels = 11,
  col = hcl.colors(11, rev = TRUE),
  main = "Total production"
)
>>>>>>> rcpparma
```

![](reference/figures/README-example-5.png)
