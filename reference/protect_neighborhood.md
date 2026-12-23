# Protect a raster by averaging over the neighborhood

Each cell is spread evenly over the cells within a distance `radius`.
For a `sdc_rast` `min_count` is compared with the number of records
within this distance.

## Usage

``` r
protect_neighborhood(x, ...)

# S3 method for class 'sdc_raster'
protect_neighborhood(x, radius = 10 * raster::res(x$value)[1], ...)

# S3 method for class 'sdc_rast'
protect_neighborhood(x, radius = 10 * terra::res(x$value)[1], ...)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) or [`sdc_raster()`](sdc_raster.md) object
  to be protected

- ...:

  not used at the moment

- radius:

  of the neighborhood to take, in the units of the map

## Value

object of the same class as `x`

## Examples

``` r
# \donttest{
# create a raster map from point data with a resolution of 500m
production <- sdc_rast(enterprises, "production", r = 500, min_count = 3)
print(production)
#> numeric sdc_rast object: 
#>    resolution: 500 500 ,  max_risk: 0.95 , min_count: 3 
#>    mean sensitivity score [0,1]:  0.1747573 
#>    contains 8348 original records (microdata): do not share this object, see release_rast().

# show which raster cells are sensitive
plot(production)


neighborhood <- protect_neighborhood(production, radius = 1000)
plot(neighborhood)


# what is the sensitivity fraction?
sensitivity_score(neighborhood)
#> [1] 0.005964215
# }
```
