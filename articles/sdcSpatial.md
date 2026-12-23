# Introduction sdcSpatial: privacy protected density maps

Plotting data on a map is a popular and helpful tool to analyze spatial
data. R makes it easy to plot spatial data with packages such as
`ggplot2`, `tmap`, `mapview` or `leaflet`. However when plotting the
spatial distribution of a *sensitive* variable, e.g. income or
unemployment, you may accidentally reveal a sensitive value of an
individual observation. *Statistical disclosure control* (SDC) deals
with problems related to privacy in connection with publishing
statistics. SDC provides measures to assess disclosure risk and methods
to reduce disclosure risk in publications while trying to minimize
information loss.

Several open source tools are available; see
[sdcTools](https://github.com/sdcTools) for a collection of them.
Commonly used tools include the standalone software tools
[$`\mu`$-argus](https://research.cbs.nl/casc/mu.htm) and
[$`\tau`$-argus](https://research.cbs.nl/casc/tau.htm) as well as the
R-packages [sdcTable](https://cran.r-project.org/package=sdcTable) and
[sdcMicro](https://cran.r-project.org/package=sdcMicro).

Traditionally, SDC software operates on values of (aggregated) records,
where it does not directly make use of spatial characteristics that
might be present in the data.

`sdcSpatial` contains functions to create spatial distribution maps,
assess the risk of disclosure in locations on the map and to suppress or
adjust locations with revealing sensitive values.

``` r

library(sdcSpatial)
```

### Data

`sdcSpatial` contains two simulated datasets with realistic locations:
`dwellings` and `enterprises`. Lets have a look at the dataset
`enterprises`.

``` r

data("enterprises")
head(enterprises)
#> Loading required namespace: sp
#>       coordinates production fined
#> 1 (80782, 448985)   408.8129 FALSE
#> 2 (81007, 448947)   587.0074 FALSE
#> 3 (81042, 448875)   566.2759 FALSE
#> 4 (81003, 448940)   581.8662 FALSE
#> 5 (80886, 448804)   854.1555 FALSE
#> 6 (80986, 448934)   624.2627 FALSE
```

`enterprises` is a `SpatialPointsDataFrame` object, but `sdc_rast` works
equally well with `sf`, `terra` and `data.frame` objects with point data
(locations).

``` r

summary(enterprises)
#>                 Length                  Class                   Mode 
#>                   8348 SpatialPointsDataFrame                     S4
```

`enterprises` contains two simulated variables: `production` (numeric)
and `fined` (logical), and we are interested in their spatial
distribution.

### View the data

Let’s first plot the locations of enterprises:

``` r

sp::plot(enterprises)
```

![](sdcSpatial_files/figure-html/unnamed-chunk-4-1.png) There are many
locations and a lot of over-plotting or *occlusion* is taking place: a
better visualization method to reveal spatial patterns in this case is
to create a raster or density plot. Since we are interested in the
spatial distribution of `production` we would like to rasterize the
data, which can be done with
[`terra::rasterize`](https://rspatial.github.io/terra/reference/rasterize.html)
or `ggplot2::geom_tile` but for didactic sake we use `sdc_rast` to
create a raster map with a 500m grid.

``` r

production <- sdc_rast(enterprises, "production", r = 500)
plot(production, value="mean", sensitive=FALSE, main="mean production")
```

![](sdcSpatial_files/figure-html/unnamed-chunk-5-1.png) We have plotted
the mean production, other stats are kept in the `production$value`
object:

``` r

terra::plot(production$value[[c("sum", "count", "mean")]])
```

![](sdcSpatial_files/figure-html/unnamed-chunk-6-1.png)

The important question is:

> Can we publish this map or does it contain sensitive values?

### Sensitive locations

Let us see how many of the values are sensitive:

``` r

print(production)
#> numeric sdc_rast object: 
#>    resolution: 500 500 ,  max_risk: 0.95 , min_count: 10 
#>    mean sensitivity score [0,1]:  0.6432039 
#>    contains 8348 original records (microdata): do not share this object, see release_rast().
```

Printing the `production` object shows that when we demand that a raster
cell should at least have 10 observations (`min_count`) and its value
should not be dominated by one enterprise (`max_risk`), then 64% of the
data in the map is sensitive!

For a 500m by 500m block a threshold of 10 enterprises is on the high
side, so let us change that into 5:

``` r

production$min_count <- 5
production$max_risk <- 0.9
# or equally 
production <- sdc_rast(
  enterprises,
  "production",
  r = 500,
  min_count = 5,
  max_risk = 0.9
)
sensitivity_score(production)
#> [1] 0.3567961
```

The score dropped, but which cells are we talking about?

``` r

plot(production)
```

![](sdcSpatial_files/figure-html/unnamed-chunk-9-1.png)

``` r

sensitive_cells <- is_sensitive(production)
```

`sensitive_cells` is a `terra` raster which can be used for further
inspection.

### Reducing sensitivity

Let us try to reduce the sensitivity of the map using a smoothing
method:

``` r

production_smoothed <- protect_smooth(production, bw = 500)
plot(production_smoothed)
```

![](sdcSpatial_files/figure-html/unnamed-chunk-10-1.png)

``` r

sensitivity_score(production_smoothed)
#> [1] 0
```

In this case smoothing removed all sensitive locations! Each cell now
has a value that is based on at least `min_count` enterprises in its
neighborhood, and is not dominated by one of them.

Enterprises that are far away hardly contribute to a cell. With
`weighted = TRUE` they also count for less when they are compared with
`min_count`, which is stricter:

``` r

production_smoothed <- protect_smooth(production, bw = 500, weighted = TRUE)
plot(production_smoothed)
```

![](sdcSpatial_files/figure-html/unnamed-chunk-11-1.png)

``` r

sensitivity_score(production_smoothed)
#> [1] 0.0515873
```

Let us remove the remaining sensitive cells

``` r

production_safe <- remove_sensitive(production_smoothed)
sensitivity_score(production_safe) # check, double check
#> [1] 0
```

`production_safe` still contains the original data of the enterprises,
because these are needed to calculate the risk. So do not share this
object, but use `release_rast`. It removes the sensitive cells and
returns just the layers that you ask for, as a `terra` raster:

``` r

mean_production <- release_rast(production_smoothed, "mean")
mean_production
#> class       : SpatRaster
#> size        : 18, 28, 1  (nrow, ncol, nlyr)
#> resolution  : 500, 500  (x, y)
#> extent      : 68500, 82500, 440000, 449000  (xmin, xmax, ymin, ymax)
#> coord. ref. : +proj=sterea +lat_0=52.1561605555556 +lon_0=5.38763888888889 +k=0.9999079 +x_0=155000 +y_0=463000 +ellps=bessel +units=m +no_defs
#> source(s)   : memory
#> name        :        mean
#> min value   :  451.747544
#> max value   : 9931.521416
```

We can improve upon the “blocky” map by using
[`terra::disagg`](https://rspatial.github.io/terra/reference/disaggregate.html).
We can plot the following:

``` r

mean_production <- terra::disagg(mean_production, 10, method = "bilinear")
# generated with R >= 3.6
# col <- hcl.colors(10, "YlOrRd", rev = TRUE)
col <- c("#FFFFC8", "#FEF1B2", "#FADC8A", "#F7C252", "#F5A400", "#F18000", 
         "#EB5500", "#D12D00", "#A90D00", "#7D0025")
terra::plot(mean_production, col=col)
```

![](sdcSpatial_files/figure-html/unnamed-chunk-14-1.png)

``` r


# library(leaflet)
# leaflet() %>% 
#   leaflet::addTiles() %>% 
#   leaflet::addRasterImage(mean_production, colors = col, opacity = 0.5)
```

`protect_quadtree` is also a protecting method, which we demonstrate
with the variable `fined`.

First we create a more fine grained (pun not intended) raster for the
variable `fined`.

``` r

fined <- sdc_rast(enterprises, "fined", min_count = 5, r = 200, max_risk = 0.8)
print(fined)
#> logical sdc_rast object: 
#>    resolution: 200 200 ,  max_risk: 0.8 , min_count: 5 
#>    mean sensitivity score [0,1]:  0.7802503 
#>    contains 8348 original records (microdata): do not share this object, see release_rast().
```

Which is rather sensitive, let us have a look at the locations:

``` r

# col <- hcl.colors(10, rev=TRUE) # generated with R >= 3.6
col <- c("#FDE333", "#BBDD38", "#6CD05E", "#00BE7D", "#00A890"
        , "#008E98",  "#007094", "#185086", "#422C70", "#4B0055")
plot(fined, "mean", col=col)
```

![](sdcSpatial_files/figure-html/unnamed-chunk-16-1.png)

The quadtree method aggregates sensitive cells with its 3 neighbors and
does this recursively: the result is as follows:

``` r

fined_qt <- protect_quadtree(fined)
plot(fined_qt, col=col)
```

![](sdcSpatial_files/figure-html/unnamed-chunk-17-1.png) which has a
sensitivity score of 0.

The method has the advantage of locally selecting the necessary
resolution to suppress sensitive values, while the `protect_smooth`
method uses a fixed bandwidth.

The protection result is blocky in comparison with the smoothing method,
but it adapts to the density of the data. The smoothing method uses one
bandwidth, so with the stricter weighted count some sparse areas remain
sensitive.

``` r

fined_smooth <- protect_smooth(fined, bw = 500, keep_resolution = FALSE, weighted = TRUE)
plot(fined_smooth, col = col)
```

![](sdcSpatial_files/figure-html/unnamed-chunk-18-1.png)

``` r

sensitivity_score(fined_smooth)
#> [1] 0.06224726
```

#### Wavelets

`protect_wavelet` (experimental) also adapts to the density of the data,
but does not have to result in blocks. Wavelets are often used to
compress images: they split a map into a coarse version and details at
different scales. Compression removes the details that you hardly see,
`protect_wavelet` removes the details that are based on too few
observations.

Each detail is a difference between two sides, for example left and
right. It is kept when both sides have at least `min_count`
observations. Dense areas therefore keep more details than sparse areas.

\<\<\<\<\<\<\< HEAD

## \|\|\|\|\|\|\| 33a6c46

``` r

fined_wavelet <- protect_wavelet(fined)
plot(fined_wavelet, col = col)
```

![](sdcSpatial_files/figure-html/unnamed-chunk-19-1.png)

``` r

sensitivity_score(fined_wavelet)
#> [1] 0
```

After removing details, `protect_wavelet` checks which observations
determine each cell, and removes more details where a cell is still
sensitive. In this map no sensitive cells are left. In other maps some
can remain, so use `release_rast` for publication, which removes them:

``` r

mean_fined <- release_rast(fined_wavelet, "mean")
```

The white cells have no value, because their count is zero after
protection. Some of them (124 of the 660) did contain enterprises.

The argument `wf` sets the type of wavelet. The default `"la8"` is
smooth, and `"haar"` consists of blocks, which looks like the result of
`protect_quadtree`:

``` r

fined_haar <- protect_wavelet(fined, wf = "haar")
plot(fined_haar, col = col)
```

![](sdcSpatial_files/figure-html/unnamed-chunk-21-1.png)

``` r

sensitivity_score(fined_haar)
#> [1] 0
```

A few things to keep in mind:

- set `min_count` and `max_risk` before calling `protect_wavelet`,
  because they determine which details are removed;
- protection methods can be combined, each step starts from the result
  of the previous step. After a first step an observation is part of
  several cells, so its share in a cell is estimated on the safe side.
  More cells can then be marked as sensitive. A useful combination is
  `protect_quadtree(protect_wavelet(x))`: it only merges the cells that
  are still sensitive after `protect_wavelet`;
- when many cells are still sensitive with `"haar"`, use a larger
  `depth`: this allows larger blocks in sparse areas;
- `check = FALSE` is faster, but skips the check of each cell. Unsafe
  cells can then remain without being marked as sensitive, so do not use
  it for a map that you want to publish.

#### Which method?

|  | `protect_smooth` | `protect_quadtree` | `protect_wavelet` |
|----|----|----|----|
| Result | smooth | blocks | smooth (`"la8"`) or blocks (`"haar"`) |
| Resolution | the same everywhere, set with `bw` | adapts to the density | adapts to the density |
| Dense areas | flattened | keep their detail if all cells in a block are safe | keep part of their detail |
| Useful for | the general spatial pattern | totals per block | local detail in a smooth map |

It is worthwhile to try more than one method, and to compare the results
with the original map.

### From `sdc_raster` to `sdc_rast`

Earlier versions of `sdcSpatial` used `sdc_raster`, which is based on
the `raster` package. It is deprecated. `sdc_rast` has the same
arguments and works with the same functions, so in most cases it is
enough to change the name. The differences are:

- the layers in `$value` are a `terra` raster instead of a `raster`
  brick;
- the object also contains the original points, so use `release_rast`
  for publication;
- after smoothing, `min_count` is compared with the number of
  observations that contribute to a cell. For `sdc_raster` `min_count`
  had hardly any effect after smoothing, so more cells can be sensitive;
- to save an object use `saveRDS(wrap(x), file)`, and
  `unwrap(readRDS(file))` to read it.

### Thanks to `terra` and `raster`

`sdcSpatial` builds upon the excellent
[terra](https://cran.r-project.org/package=terra) package, and before
that on its predecessor
[raster](https://cran.r-project.org/package=raster). \>\>\>\>\>\>\>
rcpparma
