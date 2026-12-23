\donttest{
unemployed <- sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 200)

# plot the normally rastered data
plot(unemployed, range = c(0, 1))
plot_sensitive(unemployed)

unemployed_safe <- remove_sensitive(unemployed)
plot_sensitive(unemployed_safe, range = c(0, 1))
print(unemployed_safe)
}
