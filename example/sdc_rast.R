unemployed <- sdc_rast(
  dwellings[c("x", "y")],
  dwellings$unemployed,
  r = 500,
  min_count = 10
)
print(unemployed)

# the raster layers
unemployed$value

\donttest{
# other types of point data also work
production <- sdc_rast(enterprises, "production", r = 500)
terra::plot(production$value$mean)
}
