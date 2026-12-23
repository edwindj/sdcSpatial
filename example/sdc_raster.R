\donttest{
# sdc_raster is deprecated, instead of
prod <- suppressWarnings(sdc_raster(enterprises, "production", r = 500))
print(prod)

# use
prod <- sdc_rast(enterprises, "production", r = 500)
print(prod)
}
