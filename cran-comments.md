## Release summary

This is the first CRAN submission of knownAt, version 0.2.1. It builds
historical machine-learning features using only facts that had occurred
and were known at each prediction time (dual-clock point-in-time
correctness), backed by a published temporal leakage study
(doi:10.5281/zenodo.24012991).

## Test environments

GitHub Actions R-CMD-check, all passing:

- macOS latest, R release
- Windows latest, R release
- Ubuntu latest, R devel
- Ubuntu latest, R release
- Ubuntu latest, R oldrel-1

## R CMD check results

No errors or warnings on the environments above.

## Notes

The package performs no network access. Examples and tests use only
synthetic data. Optional integrations (data.table duplicate audit,
tidymodels recipes step) are in Suggests and are used only when
installed. The python/ directory in the source repository is excluded
from the package build via .Rbuildignore.

Resubmission: fixed lookback spelling, README file URIs, and Authors@R
comment format flagged by incoming checks.
