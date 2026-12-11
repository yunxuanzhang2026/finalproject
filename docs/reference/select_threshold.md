# Select a classification threshold using the Youden Index

Select a classification threshold using the Youden Index

## Usage

``` r
select_threshold(actual, prob)
```

## Arguments

- actual:

  Observed binary outcomes.

- prob:

  Predicted probabilities.

## Value

A data frame containing the selected threshold, sensitivity, and
specificity.
