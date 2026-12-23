# Changelog

## version 1.0.0.9000

- added `sdc_rast`, the successor of `sdc_raster`. It is based on
  `terra` and keeps the original points.
- `sdc_raster` is deprecated and gives a warning, use `sdc_rast`
  instead.
- the functions for sensitivity, protection and plotting are now
  generic, and work for `sdc_rast` and `sdc_raster`.
- the disclosure risk of a protected `sdc_rast` is stricter than that of
  a `sdc_raster`: after smoothing `min_count` is compared with the
  number of records that contribute to a cell (optionally weighted), and
  the largest contributions are exact or an upper bound.
- added `release_rast`, which returns the safe cells of a `sdc_rast`
  without the original points.
- exported `protect_coarsen`.
- added `protect_wavelet` (experimental), which removes details that are
  not supported by enough records. The wavelets are “la8” (smooth,
  default), “haar” (blocks), “db2” and “db4”.
- protection methods for a `sdc_rast` can be combined: each step starts
  from the result of the previous step, and does not understate the
  disclosure risk.
- added `mask_donut`
- fixed `mask_random`
- fixed `protect_quadtree` for numeric variables: from the second zoom
  step on, the largest contributions were too small, so that sensitive
  blocks could be reported as safe. Results for numeric variables may
  change.
- `risk_type` can now be changed in `disclosure_risk` and
  `is_sensitive`, this resulted in an error.
- fixed errors in `aggregate` (numeric variables), `mask_grid` (with a
  raster), `mask_weighted_random` (without `r`), `res`, `summary` and
  `hellinger_distance`.

## version 0.6.1

CRAN release: 2025-03-15

- Fixed `max_zoom` level specification issue
  [\#12](https://github.com/edwindj/sdcSpatial/issues/12) for
  `protect_quadtree`. max_zoom = 2 resulted earlier in max_zoom = 1.
  Thanks to Martin Moehler ([@mamoeh](https://github.com/mamoeh)).
- Added earlier stopping criterion for `protect_quadtree`. Thanks to
  Martin Moehler ([@mamoeh](https://github.com/mamoeh)).
- fixed a bug in `protect_quadtree` that caused an invalid sensitive
  count (scale), issue
  [\#14](https://github.com/edwindj/sdcSpatial/issues/14). Thanks to
  Martin Mohler ([@mamoeh](https://github.com/mamoeh)).
- fixed a bug in `protect_quadtree` that was caused sometimes by
  raster::cover in which the names of the layers were dropped. Thanks to
  Michael Buchner
- fixed documentation links (to `raster`)

## version 0.5.2

CRAN release: 2022-03-24

- Added a `protect_neighborhood` function
- Fixed a bug in `protect_smooth`, it now can return a higher resolution
  version `keep_resolution=FALSE`.
- internal improvements with \$scale.
- added `mask_grid`, `mask_random`, `mask_weighted_random` and
  `mask_voronoi` functions, for perturbating points before
  rasterization.

## sdcSpatial 0.2.0.9000

- Added a `NEWS.md` file to track changes to the package.
- Added `is_sensitive_at` function to calculate sensitivity for original
  locations.
- Added `protect_coarsen` function for aggregating the raster.
- Added `protect_neighborhood` function for alternative protection
  method
- Fixed a bug in `protect_smooth`: gaussian smooth was accidentally a
  uniform smooth.
