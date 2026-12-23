# Save and restore a sdc_rast

A `sdc_rast` contains a pointer to memory, which is lost when it is
stored with [`saveRDS()`](https://rdrr.io/r/base/readRDS.html) or
[`save()`](https://rdrr.io/r/base/save.html), or sent to a parallel
process. `wrap` turns the object into a form that can be stored,
`unwrap` restores it.

## Usage

``` r
# S4 method for class 'sdc_rast'
wrap(x, ...)

# S4 method for class 'packed_sdc_rast'
unwrap(x, ...)
```

## Arguments

- x:

  `sdc_rast` object, or for `unwrap` the result of `wrap`.

- ...:

  passed on to
  [`terra::wrap()`](https://rspatial.github.io/terra/reference/wrap.html)

## Value

`wrap`: object of class `packed_sdc_rast`, `unwrap`:
[`sdc_rast()`](sdc_rast.md) object.

## Details

The wrapped object still contains the original records (microdata).

## Examples

``` r
unemployed <- sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 500)

file <- tempfile(fileext = ".rds")
saveRDS(wrap(unemployed), file)
unwrap(readRDS(file))
#> logical sdc_rast object: 
#>    resolution: 500 500 ,  max_risk: 0.95 , min_count: 10 
#>    mean sensitivity score [0,1]:  0.4249471 
#>    contains 90603 original records (microdata): do not share this object, see release_rast().
```
