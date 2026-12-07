# hypergeo2 (development version)

## Enhancements

* Update documentations.

## Bug fixes

* Request C++14 explicitly for compatibility with recent BH headers on older R
  versions whose default C++ standard is C++11.

* Apply the Boost.Math PR #1693 zeta fix during Windows configuration using a
  generated header override, without modifying the installed BH package.


# hypergeo2 0.2.0

## Enhancements

* Add `genhypergeo_cpp()` for non-vectorized implementation in `Rcpp` interface.

## Bug fixes

* Limit the return of `genhypergeo_vec()` to `NumericVector`.


# hypergeo2 0.1.0

* Initial CRAN submission.
