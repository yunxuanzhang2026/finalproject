<div id="main" class="col-md-9" role="main">

# Summarize predicted probability calibration

<div class="ref-description section level2">

Summarize predicted probability calibration

</div>

<div class="section level2">

## Usage

<div class="sourceCode">

``` r
calibration_summary(actual, prob, model, n_bins = 10)
```

</div>

</div>

<div class="section level2">

## Arguments

-   actual:

    Observed binary outcomes.

-   prob:

    Predicted probabilities.

-   model:

    Model name.

-   n\_bins:

    Number of quantile-based groups.

</div>

<div class="section level2">

## Value

A data frame for constructing calibration plots.

</div>

</div>
