# Backport the zeta.hpp fix from Boost.Math PR #1693 (Boost Software License 1.0):
# https://github.com/boostorg/math/commit/c40bef5df1084f4ee7f29c6fc8e6f83699dffc2f
# Run by configure.win; only the generated header in src/ is changed.
# From the package root: source("scripts/patch-bh.R") or Rscript scripts/patch-bh.R.

patch_bh_header <- function(header, destination) {
  before <- paste(c(
    "template <class T, class Policy>",
    "T zeta_imp_odd_integer(int s, const T& sc, const Policy& pol, const std::false_type&)",
    "{",
    "#ifdef BOOST_MATH_NO_THREAD_LOCAL_WITH_NON_TRIVIAL_TYPES",
    '   static_assert(std::is_trivially_destructible<T>::value, "Your platform does not support thread_local with non-trivial types, last checked with Mingw-x64-8.1, Jan 2021.  Please try a Mingw build with the POSIX threading model, see https://sourceforge.net/p/mingw-w64/bugs/527/");',
    "#endif",
    "   // LCOV_EXCL_START",
    "   static BOOST_MATH_THREAD_LOCAL bool is_init = false;",
    "   static BOOST_MATH_THREAD_LOCAL T results[50] = {};"
  ), collapse = "\n")
  after <- paste(c(
    "#ifdef BOOST_MATH_NO_THREAD_LOCAL_WITH_NON_TRIVIAL_TYPES",
    "// No thread_local for types with destructors (some mingw builds, see",
    "// https://sourceforge.net/p/mingw-w64/bugs/527/): they do without the cache below.",
    "template <class T, class Policy>",
    "typename std::enable_if<!std::is_trivially_destructible<T>::value, T>::type zeta_imp_odd_integer(int s, const T& sc, const Policy& pol, const std::false_type&)",
    "{",
    "   return zeta_polynomial_series(T(s), sc, pol);",
    "}",
    "",
    "template <class T, class Policy>",
    "typename std::enable_if<std::is_trivially_destructible<T>::value, T>::type zeta_imp_odd_integer(int s, const T& sc, const Policy& pol, const std::false_type&)",
    "#else",
    "template <class T, class Policy>",
    "T zeta_imp_odd_integer(int s, const T& sc, const Policy& pol, const std::false_type&)",
    "#endif",
    "{",
    "   // LCOV_EXCL_START",
    "   static BOOST_MATH_THREAD_LOCAL bool is_init = false;",
    "   static BOOST_MATH_THREAD_LOCAL T results[50] = {};"
  ), collapse = "\n")

  original <- readBin(header, what = "raw", n = file.info(header)$size)
  contents <- paste(readLines(header, warn = FALSE), collapse = "\n")
  if (grepl(after, contents, fixed = TRUE)) {
    message("BH already includes Boost.Math PR #1693; no patch needed.")
    return(invisible(FALSE))
  }
  matches <- gregexpr(before, contents, fixed = TRUE)[[1L]]
  if (length(matches) != 1L || matches[[1L]] < 0L) {
    if (grepl("Your platform does not support thread_local with non-trivial types",
              contents, fixed = TRUE)) {
      stop("BH has an unfamiliar zeta.hpp assertion; cannot apply PR #1693 safely.",
           call. = FALSE)
    }
    message("BH does not have the zeta.hpp assertion fixed by PR #1693; no patch needed.")
    return(invisible(FALSE))
  }

  patched <- sub(before, after, contents, fixed = TRUE)
  # Preserve the installed header's line endings and final newline.
  original_text <- rawToChar(original)
  newline <- if (grepl("\r\n", original_text, fixed = TRUE)) "\r\n" else "\n"
  output <- gsub("\n", newline, patched, fixed = TRUE)
  if (endsWith(original_text, "\n")) output <- paste0(output, newline)
  dir.create(dirname(destination), recursive = TRUE, showWarnings = FALSE)
  writeBin(charToRaw(output), destination)
  if (!identical(paste(readLines(destination, warn = FALSE), collapse = "\n"),
                 patched)) {
    stop("Patched zeta.hpp verification failed.", call. = FALSE)
  }
  message("Applied Boost.Math PR #1693: ", destination)
  invisible(TRUE)
}

prepare_bh_header <- function() {
  bh <- find.package("BH")
  header_path <- file.path("boost", "math", "special_functions", "zeta.hpp")
  destination <- file.path("src", header_path)
  # A previous configuration may have used another version of BH.
  if (file.exists(destination) && !file.remove(destination)) {
    stop("Could not remove the previously generated zeta.hpp.", call. = FALSE)
  }
  patch_bh_header(file.path(bh, "include", header_path), destination)
}

prepare_bh_header()
