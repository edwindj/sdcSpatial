# Calculate disclosure risk for raster cells

The disclosure risk function is used by
[`is_sensitive()`](is_sensitive.md) to determine the risk of a `raster`
cell. It returns a score between 0 and 1 for cells that have a finite
value (otherwise `NA`).

## Usage

``` r
disclosure_risk(x, ...)

# S3 method for class 'sdc_raster'
disclosure_risk(x, risk_type = x$risk_type, ...)

# S3 method for class 'sdc_rast'
disclosure_risk(x, risk_type = x$risk_type, ...)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md) object.

- ...:

  not used at the moment

- risk_type:

  `character`: "external", "internal", "discrete".

## Value

raster with the disclosure risk:
[terra::SpatRaster](https://rspatial.github.io/terra/reference/SpatRaster-class.html)
for a `sdc_rast`,
[`raster::raster()`](https://rdrr.io/pkg/raster/man/raster.html) for a
`sdc_raster`.

For a `sdc_rast` a cell in which all values are zero has risk 1:
publishing a total of zero reveals the value of each contributor.

## Details

Different risk functions include:

- external (numeric variable), calculates how much the largest value
  comprises the total sum within a cell

- internal (numeric variable), calculates how much the largest value
  comprises the sum without the second largest value

- discrete (logical variable), calculates the fraction of `TRUE` vs
  `FALSE`

## See also

Other sensitive: [`is_sensitive()`](is_sensitive.md),
[`is_sensitive_at()`](is_sensitive_at.md),
[`plot_sensitive()`](plot_sensitive.md),
[`release_rast()`](release_rast.md),
[`remove_sensitive()`](remove_sensitive.md),
[`sdc_rast()`](sdc_rast.md),
[`sensitivity_score()`](sensitivity_score.md)
