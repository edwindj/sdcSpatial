# Simulated dwellings data set

The data are generated with residence/household locations from the Dutch
open data [BAG
register](https://www.kadaster.nl/zakelijk/registraties/basisregistraties/bag/bag-producten).
The locations are realistic, but the associated data is simulated.

## Usage

``` r
dwellings
```

## Format

a `data.frame` with 90603 rows and 4 columns.

- x:

  integer, x coordinate of dwelling (crs 28992)

- y:

  integer, y coordinate of dwelling (crs 28992)

- consumption:

  numeric, simulated continuous value

- unemployed:

  logical, simulated discrete value

## Source

Basisregistratie Adressen en Gebouwen
<https://www.kadaster.nl/zakelijk/registraties/basisregistraties/bag/bag-producten>

## Examples

``` r
# \donttest{
# dwellings is a data.frame, so the coordinates can be used directly
unemployed <- sdc_rast(
  dwellings[c("x", "y")],
  dwellings$unemployed,
  r = 200,
  max_risk = 0.9
)
plot(unemployed)

sensitivity_score(unemployed)
#> [1] 0.4612737

unemployed_smoothed <- protect_smooth(unemployed, bw = 400)
plot(unemployed_smoothed, main = "Unemployment rate")

plot(unemployed_smoothed, "sum", main = "Unemployment")


# turn it into a spatial object to include the crs
dwellings_vect <- terra::vect(dwellings, geom = c("x", "y"), crs = "EPSG:28992")
consumption <- sdc_rast(dwellings_vect, "consumption", r = 500)
consumption
#> numeric sdc_rast object: 
#>    resolution: 500 500 ,  max_risk: 0.95 , min_count: 10 
#>    mean sensitivity score [0,1]:  0.4207188 
#>    contains 90603 original records (microdata): do not share this object, see release_rast().
plot(consumption)

# }
```
