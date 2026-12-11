<div id="main" class="col-md-9" role="main">

# finalproject

<div class="section level1">

<div class="section level2">

## Beyond Accuracy: Comparing Interpretability and Fairness in Public Health Prediction

**Yunxuan Zhang \| BST260, Fall 2026**

This project examines the predictive performance and interpretability of
Logistic Regression and Random Forest using two public health datasets.
The comparison focuses on discrimination, calibration, predictor
importance, and differences in classification errors across demographic
and geographic groups.

<div class="section level3">

### NHANES Analysis

The first analysis examines the association between BMI and elevated
measured blood pressure among U.S. adults aged 20 years or older. Model
performance is evaluated across age and sex groups, with particular
attention to differences in false negative rates.

</div>

<div class="section level3">

### CDC Firearm Mortality Analysis

The second analysis examines geographic and temporal variation in
firearm mortality across U.S. states. The models are compared in their
ability to identify state-years with relatively high firearm mortality
rates.

</div>

<div class="section level3">

### Main Findings

Logistic Regression achieved higher overall ROC-AUC and lower Brier
scores in both analyses. However, better overall discrimination did not
consistently correspond to lower false negative rates or smaller
differences in classification errors across groups.

The NHANES analysis found an adjusted BMI odds ratio of 1.041 (95% CI:
1.029–1.052). On the held-out participants, ROC-AUC was 0.7222 for
Logistic Regression and 0.6913 for Random Forest. The CDC analysis found
higher mean state-level mortality in the South than in other regions; on
held-out geographic units, ROC-AUC was 0.8184 and 0.7785, respectively,
while Random Forest had a lower false negative rate (0.1270 versus
0.3016).

These findings highlight the importance of evaluating multiple aspects
of predictive performance rather than relying on overall accuracy alone.

</div>

<div class="section level3">

### Reproducibility

The project is organized as an R package and includes reproducible
Quarto analysis documents and shared functions for model evaluation,
threshold selection, calibration, and cluster bootstrap sampling.

</div>

<div class="section level3">

### Project Website

[View the final project
website](https://yunxuanzhang2026.github.io/finalproject/)

</div>

</div>

</div>

</div>
