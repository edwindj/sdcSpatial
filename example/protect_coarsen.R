unemployed <- sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 250)
sensitivity_score(unemployed)

coarse <- protect_coarsen(unemployed, fact = 2)
sensitivity_score(coarse)
