# Simulated data set with enterprise locations.

`enterprises` is generated from the dutch open data [BAG
register](https://www.kadaster.nl/zakelijk/registraties/basisregistraties/bag/bag-producten).
The locations are realistic, but the associated data is simulated.

## Usage

``` r
enterprises
```

## Format

An object of class `SpatialPointsDataFrame` with 8348 rows and 2
columns.

- production:

  `numeric` simulated production (lognormal).

- fined:

  logical simulated variable if an enterprise is fined or not.

## Source

Basisregistratie Adressen en Gebouwen:
<https://www.kadaster.nl/zakelijk/registraties/basisregistraties/bag/bag-producten>

## Examples

``` r
# \donttest{
production <- sdc_rast(enterprises, "production", min_count = 10)
print(production)
#> numeric sdc_rast object: 
#>    resolution: 200 200 ,  max_risk: 0.95 , min_count: 10 
#>    mean sensitivity score [0,1]:  0.8581363 
#>    contains 8348 original records (microdata): do not share this object, see release_rast().

# show the average production per cell
plot(production, "mean")

production$min_count <- 2 # adjust norm for sdc
plot(production)


production_safe <- remove_sensitive(production)
plot(production_safe)

# }
```
