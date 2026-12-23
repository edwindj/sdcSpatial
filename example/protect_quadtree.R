\donttest{
fined <- sdc_rast(enterprises, "fined", r = 200, min_count = 5)
plot(fined)

fined_qt <- protect_quadtree(fined)
plot(fined_qt)
sensitivity_score(fined_qt)

# blocks of at most 2^2 = 4 cells wide
protect_quadtree(fined, max_zoom = 2)
}
