unemployed <- sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 500)

# protect the map, and release the unemployment rate
unemployed |>
  protect_smooth(bw = 750) |>
  release_rast("mean")
