\donttest{
# dwellings is a data.frame, so the coordinates can be used directly
unemployed <- sdc_rast(
  dwellings[c("x", "y")],
  dwellings$unemployed,
  r = 200,
  max_risk = 0.9
)
plot(unemployed)
sensitivity_score(unemployed)

unemployed_smoothed <- protect_smooth(unemployed, bw = 400)
plot(unemployed_smoothed, main = "Unemployment rate")
plot(unemployed_smoothed, "sum", main = "Unemployment")

# turn it into a spatial object to include the crs
dwellings_vect <- terra::vect(dwellings, geom = c("x", "y"), crs = "EPSG:28992")
consumption <- sdc_rast(dwellings_vect, "consumption", r = 500)
consumption
plot(consumption)
}
