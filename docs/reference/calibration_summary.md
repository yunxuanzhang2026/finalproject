# Summarize predicted probability calibration

Summarize predicted probability calibration

## Usage

``` r
calibration_summary(actual, prob, model, n_bins = 10)
```

## Arguments

- actual:

  Observed binary outcomes.

- prob:

  Predicted probabilities.

- model:

  Model name.

- n_bins:

  Number of quantile-based groups.

## Value

A data frame for constructing calibration plots.
