library(testthat)
library(sdcSpatial)

# CRAN allows two threads
RcppParallel::setThreadOptions(numThreads = 2)

test_check("sdcSpatial")
