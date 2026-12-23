\donttest{
production <- sdc_rast(enterprises, "production")

# add the sensitive variable to original data set.
enterprises$sensitive <- is_sensitive_at(production, enterprises)

# which part of the enterprises is at a sensitive location?
mean(enterprises$sensitive)
}
