unemployed <- sdc_rast(
  dwellings[c("x", "y")],
  dwellings$unemployed,
  r = 200,
  min_count = 10
)
sensitivity_score(unemployed)

protected <- protect_wavelet(unemployed)
sensitivity_score(protected)

# blocks instead of a smooth map
blocks <- protect_wavelet(unemployed, wf = "haar")
sensitivity_score(blocks)

# \donttest{
plot(protected)
plot(blocks)
# the remaining sensitive cells are removed
terra::plot(release_rast(protected))
# }
