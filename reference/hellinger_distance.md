# hellinger distance

Hellinger distance calculates the difference between two probability
distributions. It is 0 when they are equal and 1 when they do not
overlap.

## Usage

``` r
hellinger_distance(x, y, ..., normalize = TRUE)
```

## Arguments

- x:

  matrix

- y:

  matrix

- ...:

  not used at the moment

- normalize:

  `logical`, should `x` and `y` be scaled to sum to 1?

## Value

`numeric` distance
