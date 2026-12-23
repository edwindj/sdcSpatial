\donttest{
# create a raster map from point data with a resolution of 500m
production <- sdc_rast(enterprises, "production", r = 500, min_count = 3)
print(production)

# show which raster cells are sensitive
plot(production)

neighborhood <- protect_neighborhood(production, radius = 1000)
plot(neighborhood)

# what is the sensitivity fraction?
sensitivity_score(neighborhood)
}
