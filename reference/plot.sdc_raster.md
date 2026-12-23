# Plot a sdc_rast or sdc_raster object

Plot an object together with its sensitivity.

## Usage

``` r
# S3 method for class 'sdc_raster'
plot(
  x,
  value = "mean",
  sensitive = TRUE,
  ...,
  main = paste(substitute(x)),
  col
)

# S3 method for class 'sdc_rast'
plot(
  x,
  value = "mean",
  sensitive = TRUE,
  ...,
  main = deparse1(substitute(x)),
  col = Blues10
)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md) object
  to be plotted

- value:

  `character` which value layer to be used for plotting, e.g. "sum",
  "count", "mean" (default).

- sensitive:

  `logical` show the sensitivity in the plot?

- ...:

  passed on to
  [`terra::plot()`](https://rspatial.github.io/terra/reference/plot.html)
  or [`raster::plot()`](https://rdrr.io/r/base/plot.html)

- main:

  title of plot

- col:

  color palette to be used, passed on to
  [`raster::plot()`](https://rdrr.io/r/base/plot.html).

## Details

When `sensitive` is set to `TRUE`, a side-by-side plot will be made of
the `value` and its `sensitivity`.

## See also

Other plotting: [`plot_sensitive()`](plot_sensitive.md)
