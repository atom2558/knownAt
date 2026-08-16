## Release summary

This is the first CRAN submission of knownAt, version 0.1.0.

## Test environments

Development validation used an isolated R 4.3.0 WebAssembly runtime: the
base-R integration checks passed, as did 35 test blocks and 134 expectations
through a dependency-free compatibility harness. The conditional data.table
test was skipped because data.table was unavailable there.

Before submission, add standard native-R environments and the result of
`R CMD check --as-cran`; that command was not available in the build
environment used for this draft.

## Notes

The package performs no network access. Examples and tests use only synthetic
data. Replace the placeholder maintainer identity in DESCRIPTION before a CRAN
submission.
