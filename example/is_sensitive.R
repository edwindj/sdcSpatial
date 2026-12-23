\donttest{
# create a 1km grid
unemployed <- sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 1e3)
print(unemployed)

# retrieve the sensitive cells
is_sensitive(unemployed)

# with a different norm
is_sensitive(unemployed, min_count = 20)
}
