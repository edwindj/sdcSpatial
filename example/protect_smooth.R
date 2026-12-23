\donttest{
library(sdcSpatial)

# create a sdc_rast from point data, with a resolution of 200m
production <- sdc_rast(enterprises, "production", r = 200, min_count = 3)
print(production)

# show which raster cells are sensitive
plot(production)

# but we can also retrieve directly the raster
sensitive <- is_sensitive(production)

# what is the sensitivity fraction?
sensitivity_score(production)

# let's smooth to reduce the sensitivity
smoothed <- protect_smooth(production, bw = 400)
plot(smoothed)

# let's smooth to reduce the sensitivity, with higher resolution
smoothed <- protect_smooth(production, bw = 400, smooth_fact = 4, keep_resolution = FALSE)
plot(smoothed)

# what is the sensitivity fraction?
sensitivity_score(smoothed)

# let's communicate! This removes the remaining sensitive cells and the original data
safe <- release_rast(smoothed, c("mean", "sum"))

# and create a contour plot
terra::contour(safe$mean, filled = TRUE, nlevels = 6, main = "Mean production")
terra::contour(
  safe$sum,
  filled = TRUE,
  nlevels = 11,
  col = hcl.colors(11, rev = TRUE),
  main = "Total production"
)
}
