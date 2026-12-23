# Protect a raster with wavelets

`protect_wavelet` decomposes the map into averages of blocks and details
at different scales, and removes the details that are not supported by
enough records. The resolution of the result thus depends on the local
number of records: detailed in dense areas, and coarse in sparse areas.

## Usage

``` r
protect_wavelet(x, ...)

# S3 method for class 'sdc_rast'
protect_wavelet(
  x,
  wf = c("la8", "haar", "db2", "db4"),
  depth = if (wf == "haar") 4 else 2,
  check = TRUE,
  coarsen = TRUE,
  clip = TRUE,
  empty_na = TRUE,
  weighted = FALSE,
  min_weight = if (isTRUE(check)) 0.01 else 0.3,
  ...
)
```

## Arguments

- x:

  [`sdc_rast()`](sdc_rast.md) object to be protected.

- ...:

  not used at the moment

- wf:

  `character`, name of the wavelet: "la8", "haar", "db2" or "db4".

- depth:

  `integer`, number of scales. The filters of the smooth wavelets are
  wide, so these need fewer scales than "haar". A larger `depth` gives
  fewer sensitive cells, but a smoother map.

- check:

  `logical`, should be calculated which records determine each cell? See
  details.

- coarsen:

  `logical`, should also details be removed that result in a sensitive
  cell? For each sensitive cell the finest details are removed, until
  the cell is not sensitive or only the average at the largest scale is
  left. If `FALSE` more details are kept, but also more sensitive cells.
  Needs `check = TRUE`. For "haar" this is also done for cells with at
  least `min_count` records that would get a count of zero (or less), so
  these stay on the map.

- clip:

  `logical`, removing details can result in small negative values. If
  `TRUE` these are set to zero, after which the map is rescaled to its
  original total.

- empty_na:

  `logical`, should cells with a count of zero be `NA`? Otherwise their
  `sum` and `count` are 0. A cell with records of which the sum is zero
  is always 0.

- weighted:

  `logical`, how to count the records that determine a cell: `FALSE`
  counts each record as 1, `TRUE` counts it as its weight divided by the
  largest weight in the cell. The latter is stricter. Also used for the
  support of the details.

- min_weight:

  `numeric`, records with a weight of less than `min_weight` times the
  largest weight are not counted. It is used for the details and for the
  cells. The default is larger for `check = FALSE`, see details.

## Value

[`sdc_rast()`](sdc_rast.md) object

## Details

The `sum` and `count` layers are decomposed with a two-dimensional
discrete wavelet transform. At each scale there are three detail
coefficients per block, one for each direction: x (left versus right), y
(top versus bottom) and diagonal. A detail compares two sides: the cells
with a positive and those with a negative weight. It is only kept when
each side has at least `min_count` records. The largest scale is
`2^depth` cells.

The `count` is transformed back without the details that were removed.
The `mean` of a cell is the weighted mean of the records with a positive
weight in that cell, and `sum` is `count` times `mean`, rescaled to its
original total. (Dividing a transformed `sum` by a transformed `count`
gives extreme values where these are almost zero.)

A detail can be supported while one of the resulting cells is not. With
`check = TRUE` it is therefore calculated which records determine the
value of each cell, with their weights. This is used for `min_count` and
`max_risk` by [`is_sensitive()`](is_sensitive.md). When this makes a
cell sensitive, more details are removed (see `coarsen`). Places where
only the average at the largest scale is left can still be sensitive:
use a larger `depth`, or remove these cells with
[`remove_sensitive()`](remove_sensitive.md) or
[`release_rast()`](release_rast.md).

With `check = FALSE` only the details are judged. This is faster for
large maps, but **unsafe cells can remain in the result without being
marked as sensitive**, and `max_risk` is not used for a numeric
variable. The only cells that are marked are those with less than
`min_count` records at the largest scale. The filters of the smooth
wavelets cover many cells (64 for the finest details of "la8"), most of
them with a small weight. A small `min_weight` would count these
records, and almost all details would be kept. The default is therefore
larger for `check = FALSE`.

`min_count` and `max_risk` are used in the transformation, so set these
before calling `protect_wavelet`.

Protection methods can be combined: `protect_wavelet` can be used after
another method, and the other methods after `protect_wavelet` with
`check = TRUE` and `clip = TRUE`. Each step starts from the result of
the previous step. A record is then part of several cells, so its
contribution to a cell is not known exactly: an upper bound is used,
which can mark more cells as sensitive than necessary.

The method is experimental, its details may change.

## Wavelets

- "haar": each scale consists of blocks. The result is blocky, like that
  of [`protect_quadtree()`](protect_quadtree.md).

- "la8": smooth wavelet that is often used for images. A record can
  influence cells at a distance of almost `7 * 2^depth` cells, mostly
  with a small weight. With `check = TRUE` this is much slower than
  "haar".

- "db2", "db4": wavelets of Daubechies, between these two in smoothness.

## See also

Other protection methods: [`protect_coarsen()`](protect_coarsen.md),
[`protect_quadtree()`](protect_quadtree.md),
[`protect_smooth()`](protect_smooth.md),
[`release_rast()`](release_rast.md),
[`remove_sensitive()`](remove_sensitive.md)

## Examples

``` r
unemployed <- sdc_rast(
  dwellings[c("x", "y")],
  dwellings$unemployed,
  r = 200,
  min_count = 10
)
sensitivity_score(unemployed)
#> [1] 0.4572576

protected <- protect_wavelet(unemployed)
sensitivity_score(protected)
#> [1] 0.005380201

# blocks instead of a smooth map
blocks <- protect_wavelet(unemployed, wf = "haar")
sensitivity_score(blocks)
#> [1] 0

# \donttest{
plot(protected)

plot(blocks)

# the remaining sensitive cells are removed
terra::plot(release_rast(protected))

# }
```
