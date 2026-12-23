unemployed <- sdc_rast(dwellings[c("x", "y")], dwellings$unemployed, r = 500)

file <- tempfile(fileext = ".rds")
saveRDS(wrap(unemployed), file)
unwrap(readRDS(file))
