# BMI and Elevated Blood Pressure in U.S. Adults

## Abstract

Prediction models may perform well overall while missing positive
observations in specific demographic groups. This analysis examines BMI
and elevated measured blood pressure among U.S. adults using 6,919
complete NHANES records representing 4,424 unique participants. Higher
BMI was associated with higher adjusted odds of elevated measured blood
pressure (OR = 1.041, 95% CI: 1.029–1.052). On the held-out
participants, Logistic Regression achieved a higher ROC-AUC (0.7222
versus 0.6913) and a lower Brier score than Random Forest. However, it
showed a larger difference in false negative rates between the youngest
and oldest age groups. These findings indicate that better overall
discrimination does not necessarily correspond to smaller differences in
classification errors.

## Introduction

This analysis examines the association between BMI and elevated measured
blood pressure among U.S. adults aged 20 years or older. Previous
research using NHANES data has examined this association and its
variation by sex ([Roka et al. 2015](#ref-Roka2015)). I will compare
Logistic Regression and Random Forest in terms of discrimination,
calibration, predictor importance, and differences in classification
errors across age and sex groups.

## Data Source

The data were obtained from the `NHANES` R package, version 2.1.4, which
includes data from the 2009–2010 and 2011–2012 National Health and
Nutrition Examination Survey cycles.

The original survey data were collected by the National Center for
Health Statistics (NCHS). The dataset used in this analysis was
resampled for educational purposes to account for unequal sampling
probabilities in the original survey.

Further information about data collection, variable definitions, and
survey design is available from the [CDC NHANES
website](https://www.cdc.gov/nchs/nhanes/).

## Data Preparation

Code

``` r

library(NHANES)
library(finalproject)

data("NHANES", package = "NHANES")

nhanes_adults <- subset(NHANES, Age >= 20)

vars <- c("ID", "Age", "Sex", "BMI",
          "BPSysAve", "BPDiaAve", "Smoke100")

nhanes_data <- nhanes_adults[, vars]

dim(nhanes_data)
```

    [1] 7235    7

### Missing Data

Code

``` r

# Examine missing values
colSums(is.na(nhanes_data))
```

          ID      Age      Sex      BMI BPSysAve BPDiaAve Smoke100
           0        0        0       63      264      264        0 

Code

``` r

# Retain complete records
nhanes_complete <- nhanes_data[complete.cases(nhanes_data), ]

# Check analysis sample size
nrow(nhanes_complete)
```

    [1] 6919

Code

``` r

length(unique(nhanes_complete$ID))
```

    [1] 4424

### Outcome Definition

Code

``` r

nhanes_complete$ElevatedBP <- ifelse(
  nhanes_complete$BPSysAve >= 130 |
    nhanes_complete$BPDiaAve >= 80,
  1, 0
)

table(nhanes_complete$ElevatedBP)
```

       0    1
    4481 2438 

Code

``` r

prop.table(table(nhanes_complete$ElevatedBP))
```

            0         1
    0.6476369 0.3523631 

### Age Groups

Code

``` r

nhanes_complete$AgeGroup <- cut(
  nhanes_complete$Age,
  breaks = c(20, 40, 60, Inf),
  labels = c("20–39", "40–59", "60+"),
  right = FALSE
)

table(nhanes_complete$AgeGroup)
```

    20–39 40–59   60+
     2566  2604  1749 

### Data Quality Checks

Code

``` r

# Examine zero diastolic blood pressure values
subset(nhanes_complete, BPDiaAve == 0)
```

            ID Age    Sex   BMI BPSysAve BPDiaAve Smoke100 ElevatedBP AgeGroup
    33   51711  59 female 25.79      150        0       No          1    40–59
    34   51711  59 female 25.79      150        0       No          1    40–59
    599  52842  77 female 33.41      159        0       No          1      60+
    942  53529  57 female 23.81       97        0      Yes          0    40–59
    1026 53724  59 female 45.96      129        0       No          0    40–59
    1188 54082  28 female 34.22      107        0       No          0    20–39
    1727 55194  75 female 42.75      100        0       No          0      60+
    1849 55473  54   male 40.12      135        0       No          1    40–59
    2915 57777  80 female 19.81      134        0      Yes          1      60+
    3044 58032  67 female 24.56      153        0       No          1      60+
    3082 58115  79 female 26.91      150        0       No          1      60+
    3223 58414  80   male 24.37      148        0       No          1      60+
    3571 59111  80 female 26.01      117        0       No          0      60+
    4892 61908  68 female 29.82      139        0       No          1      60+
    4990 62138  20   male 25.28      106        0       No          0    20–39
    5358 62840  60   male 35.80      127        0      Yes          0      60+
    5508 63097  70   male 21.60      126        0      Yes          0      60+
    5509 63097  70   male 21.60      126        0      Yes          0      60+
    6124 64298  68 female 33.50      135        0       No          1      60+
    6706 65510  65 female 20.50      116        0       No          0      60+
    8609 69237  49 female 33.30      120        0       No          0    40–59
    8701 69425  66 female 27.50      122        0       No          0      60+
    9349 70664  70 female 33.10      152        0      Yes          1      60+

Code

``` r

# Examine unusually high BMI values
subset(nhanes_complete, BMI > 60)
```

            ID Age    Sex   BMI BPSysAve BPDiaAve Smoke100 ElevatedBP AgeGroup
    345  52315  52 female 81.25      111       77       No          0    40–59
    346  52315  52 female 81.25      111       77       No          0    40–59
    1070 53834  70 female 63.89      124       88      Yes          1      60+
    1365 54461  72 female 65.19      160       75       No          1      60+
    1896 55580  60 female 66.96      134       63       No          1      60+
    3786 59522  37   male 63.91       92       64      Yes          0    20–39
    3787 59522  37   male 63.91       92       64      Yes          0    20–39
    3866 59688  39 female 67.83      124       75      Yes          0    20–39
    4573 61236  22 female 61.01      103       64      Yes          0    20–39
    4812 61693  33 female 68.63      119       78       No          0    20–39
    8099 68256  46 female 62.80      148       87       No          1    40–59
    8598 69207  30 female 69.00      108       72       No          0    20–39
    9044 70026  31   male 63.30      132       84       No          1    20–39
    9257 70466  25 female 80.60      132       80       No          1    20–39

Code

``` r

# Check the number of affected records
sum(nhanes_complete$BPDiaAve == 0)
```

    [1] 23

Code

``` r

sum(nhanes_complete$BMI > 60)
```

    [1] 14

## Descriptive Analysis

### Continuous Variables

Code

``` r

continuous_vars <- c("Age", "BMI", "BPSysAve", "BPDiaAve")

summary(nhanes_complete[, continuous_vars])
```

          Age             BMI           BPSysAve      BPDiaAve
     Min.   :20.00   Min.   :15.02   Min.   : 78   Min.   :  0.00
     1st Qu.:33.00   1st Qu.:24.10   1st Qu.:109   1st Qu.: 64.00
     Median :46.00   Median :27.79   Median :119   Median : 71.00
     Mean   :47.16   Mean   :28.78   Mean   :121   Mean   : 70.17
     3rd Qu.:60.00   3rd Qu.:32.21   3rd Qu.:130   3rd Qu.: 78.00
     Max.   :80.00   Max.   :81.25   Max.   :226   Max.   :116.00  

### Categorical Variables

Code

``` r

table(nhanes_complete$Sex)
```

    female   male
      3499   3420 

Code

``` r

prop.table(table(nhanes_complete$Sex))
```

       female      male
    0.5057089 0.4942911 

Code

``` r

table(nhanes_complete$Smoke100)
```

      No  Yes
    3832 3087 

Code

``` r

prop.table(table(nhanes_complete$Smoke100))
```

           No       Yes
    0.5538373 0.4461627 

### Characteristics by Blood Pressure Status

Code

``` r

aggregate(
  cbind(Age, BMI) ~ ElevatedBP,
  data = nhanes_complete,
  FUN = mean
)
```

      ElevatedBP      Age      BMI
    1          0 43.49721 28.17104
    2          1 53.88228 29.90783

Code

``` r

aggregate(
  cbind(Age, BMI) ~ ElevatedBP,
  data = nhanes_complete,
  FUN = sd
)
```

      ElevatedBP      Age     BMI
    1          0 16.13169 6.46295
    2          1 16.20181 6.89933

Code

``` r

table(nhanes_complete$Sex, nhanes_complete$ElevatedBP)
```

                0    1
      female 2421 1078
      male   2060 1360

Code

``` r

table(nhanes_complete$Smoke100, nhanes_complete$ElevatedBP)
```

             0    1
      No  2556 1276
      Yes 1925 1162

### Summary Table

Code

``` r

# Format continuous variables as mean (SD)
mean_sd <- function(x) {
  sprintf("%.2f (%.2f)", mean(x), sd(x))
}

# Format categorical variables as count (percentage)
n_pct <- function(x) {
  sprintf("%d (%.2f%%)", sum(x), 100 * mean(x))
}

# Separate observations by blood pressure status
bp0 <- subset(nhanes_complete, ElevatedBP == 0)
bp1 <- subset(nhanes_complete, ElevatedBP == 1)

# Summarize sample characteristics
summarize_sample <- function(d) {
  c(
    nrow(d),
    mean_sd(d$Age),
    mean_sd(d$BMI),
    n_pct(d$Sex == "female"),
    n_pct(d$Sex == "male"),
    n_pct(d$Smoke100 == "Yes")
  )
}

table1 <- data.frame(
  Characteristic = c(
    "Number of records",
    "Age, mean (SD)",
    "BMI, mean (SD)",
    "Female, n (%)",
    "Male, n (%)",
    "Smoking history, n (%)"
  ),
  Overall = summarize_sample(nhanes_complete),
  `Non-elevated BP` = summarize_sample(bp0),
  `Elevated BP` = summarize_sample(bp1),
  check.names = FALSE
)

knitr::kable(
  table1,
  caption = "Table 1. Characteristics of the NHANES analysis sample."
)
```

| Characteristic         | Overall       | Non-elevated BP | Elevated BP   |
|:-----------------------|:--------------|:----------------|:--------------|
| Number of records      | 6919          | 4481            | 2438          |
| Age, mean (SD)         | 47.16 (16.90) | 43.50 (16.13)   | 53.88 (16.20) |
| BMI, mean (SD)         | 28.78 (6.67)  | 28.17 (6.46)    | 29.91 (6.90)  |
| Female, n (%)          | 3499 (50.57%) | 2421 (54.03%)   | 1078 (44.22%) |
| Male, n (%)            | 3420 (49.43%) | 2060 (45.97%)   | 1360 (55.78%) |
| Smoking history, n (%) | 3087 (44.62%) | 1925 (42.96%)   | 1162 (47.66%) |

Table 1. Characteristics of the NHANES analysis sample. {.table
.caption-top}

## Data Visualization

### BMI Distribution by Blood Pressure Status

Code

``` r

library(ggplot2)

nhanes_complete$BPStatus <- factor(
  nhanes_complete$ElevatedBP,
  levels = c(0, 1),
  labels = c("Non-elevated BP", "Elevated BP")
)

ggplot(nhanes_complete, aes(x = BMI, fill = BPStatus)) +
  geom_density(alpha = 0.35) +
  scale_fill_manual(values = c("#4E79A7", "#E15759")) +
  labs(
    title = "BMI Distribution by Blood Pressure Status",
    x = "BMI (kg/m²)",
    y = "Density",
    fill = "Blood Pressure Status"
  ) +
  theme_minimal()
```

![](nhanes_analysis_files/figure-html/unnamed-chunk-10-1.png)

The BMI distribution is shifted toward higher values among observations
with elevated measured blood pressure. However, the two distributions
overlap substantially, suggesting that BMI alone may have limited
ability to distinguish between the two outcome groups.

### BMI and Elevated Measured Blood Pressure

Code

``` r

ggplot(nhanes_complete, aes(x = BMI, y = ElevatedBP)) +
  geom_smooth(
    method = "glm",
    method.args = list(family = binomial),
    formula = y ~ x,
    se = FALSE,
    color = "#4E79A7"
  ) +
  labs(
    title = "BMI and Predicted Probability of Elevated Blood Pressure",
    x = "BMI (kg/m²)",
    y = "Predicted Probability"
  ) +
  theme_minimal()
```

![](nhanes_analysis_files/figure-html/unnamed-chunk-11-1.png)

The predicted probability of elevated measured blood pressure increases
with BMI in the unadjusted Logistic Regression model. This association
does not account for differences in age, sex, or smoking history.
Predictions at extremely high BMI values should also be interpreted with
caution because relatively few observations are available in this range.

### Elevated Blood Pressure by Age and Sex

Code

``` r

subgroup_bp <- aggregate(
  ElevatedBP ~ AgeGroup + Sex,
  data = nhanes_complete,
  FUN = mean
)

ggplot(subgroup_bp, aes(
  x = AgeGroup,
  y = ElevatedBP,
  fill = Sex
)) +
  geom_col(position = "dodge", width = 0.65) +
  scale_y_continuous(labels = scales::label_percent()) +
  scale_fill_manual(values = c("#E15759", "#4E79A7")) +
  labs(
    title = "Elevated Blood Pressure by Age and Sex",
    x = "Age Group",
    y = "Proportion with Elevated BP",
    fill = "Sex"
  ) +
  theme_minimal()
```

![](nhanes_analysis_files/figure-html/unnamed-chunk-12-1.png)

The proportion of observations with elevated measured blood pressure
increases across age groups for both sexes. Males have higher
proportions in the 20–39 and 40–59 age groups, while females have a
slightly higher proportion in the 60+ age group. These differences
suggest that age-specific patterns may be important when examining model
performance across demographic groups.

## Association Analysis

### Multivariable Logistic Regression

Code

``` r

logit_assoc <- glm(
  ElevatedBP ~ BMI + Age + Sex + Smoke100,
  data = nhanes_complete,
  family = binomial
)

summary(logit_assoc)
```

    Call:
    glm(formula = ElevatedBP ~ BMI + Age + Sex + Smoke100, family = binomial,
        data = nhanes_complete)

    Coefficients:
                 Estimate Std. Error z value Pr(>|z|)
    (Intercept) -3.955216   0.155352 -25.460   <2e-16 ***
    BMI          0.039661   0.004003   9.909   <2e-16 ***
    Age          0.039364   0.001657  23.753   <2e-16 ***
    Sexmale      0.501736   0.054339   9.234   <2e-16 ***
    Smoke100Yes  0.047559   0.054292   0.876    0.381
    ---
    Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1

    (Dispersion parameter for binomial family taken to be 1)

        Null deviance: 8979.4  on 6918  degrees of freedom
    Residual deviance: 8183.7  on 6914  degrees of freedom
    AIC: 8193.7

    Number of Fisher Scoring iterations: 4

### Cluster-Robust Standard Errors

Code

``` r

library(sandwich)
library(lmtest)
```

    Loading required package: zoo

    Attaching package: 'zoo'

    The following objects are masked from 'package:base':

        as.Date, as.Date.numeric

Code

``` r

cluster_vcov <- vcovCL(
  logit_assoc,
  cluster = nhanes_complete$ID
)

robust_results <- coeftest(
  logit_assoc,
  vcov. = cluster_vcov
)

robust_results
```

    z test of coefficients:

                  Estimate Std. Error  z value  Pr(>|z|)
    (Intercept) -3.9552164  0.2183212 -18.1165 < 2.2e-16 ***
    BMI          0.0396606  0.0058323   6.8001 1.045e-11 ***
    Age          0.0393640  0.0022708  17.3348 < 2.2e-16 ***
    Sexmale      0.5017362  0.0795566   6.3067 2.851e-10 ***
    Smoke100Yes  0.0475585  0.0798869   0.5953    0.5516
    ---
    Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1

### Adjusted Odds Ratios

Code

``` r

beta <- coef(logit_assoc)
robust_se <- sqrt(diag(cluster_vcov))

or_table <- data.frame(
  Predictor = names(beta),
  OR = exp(beta),
  Lower95CI = exp(beta - 1.96 * robust_se),
  Upper95CI = exp(beta + 1.96 * robust_se),
  P_value = robust_results[, 4]
)

# Exclude the intercept
or_table <- or_table[-1, ]

or_table$Predictor <- c(
  "BMI (per 1 kg/m²)",
  "Age (per year)",
  "Male vs. Female",
  "Smoking history (Yes vs. No)"
)

or_table$P_value <- format.pval(
  or_table$P_value,
  digits = 3,
  eps = 0.001
)
knitr::kable(
  or_table,
  digits = 4,
  row.names = FALSE,
  caption = "Table 2. Adjusted odds ratios with participant-clustered 95% confidence intervals."
)
```

| Predictor                    |     OR | Lower95CI | Upper95CI | P_value |
|:-----------------------------|-------:|----------:|----------:|:--------|
| BMI (per 1 kg/m²)            | 1.0405 |    1.0286 |    1.0524 | \<0.001 |
| Age (per year)               | 1.0401 |    1.0355 |    1.0448 | \<0.001 |
| Male vs. Female              | 1.6516 |    1.4131 |    1.9303 | \<0.001 |
| Smoking history (Yes vs. No) | 1.0487 |    0.8967 |    1.2265 | 0.552   |

Table 2. Adjusted odds ratios with participant-clustered 95% confidence
intervals. {.table .caption-top}

After adjusting for age, sex, and smoking history, higher BMI was
associated with higher odds of elevated measured blood pressure (OR =
1.041, 95% CI: 1.029–1.052). Age and male sex were also positively
associated with the outcome.

The confidence interval for smoking history included 1, indicating
limited evidence of an independent association in this model.

Confidence intervals were calculated using standard errors clustered by
participant ID to account for repeated records. These results describe
associations within the analysis sample and should not be interpreted as
causal effects.

## Predictive Modeling

### Participant-Level Train-Test Split

Code

``` r

set.seed(260)

participant_data <- unique(
  nhanes_complete[, c("ID", "ElevatedBP")]
)

train_ids <- unlist(
  lapply(
    split(participant_data$ID, participant_data$ElevatedBP),
    function(ids) {
      sample(ids, size = floor(0.8 * length(ids)))
    }
  )
)

train_data <- subset(nhanes_complete, ID %in% train_ids)
test_data <- subset(nhanes_complete, !ID %in% train_ids)

# Number of records
nrow(train_data)
```

    [1] 5558

Code

``` r

nrow(test_data)
```

    [1] 1361

Code

``` r

# Number of unique participants
length(unique(train_data$ID))
```

    [1] 3538

Code

``` r

length(unique(test_data$ID))
```

    [1] 886

Code

``` r

# Check for data leakage
length(intersect(train_data$ID, test_data$ID))
```

    [1] 0

Code

``` r

# Outcome proportions
prop.table(table(train_data$ElevatedBP))
```

            0         1
    0.6451961 0.3548039 

Code

``` r

prop.table(table(test_data$ElevatedBP))
```

            0         1
    0.6576047 0.3423953 

The training set contains 5,558 records representing 3,538 unique
participants, while the test set contains 1,361 records representing 886
unique participants. No participant appears in both sets. The proportion
of elevated measured blood pressure is similar between the training and
test sets (35.48% and 34.24%, respectively).

### Logistic Regression

Code

``` r

logit_pred <- glm(
  ElevatedBP ~ BMI + Age + Sex + Smoke100,
  data = train_data,
  family = binomial
)

summary(logit_pred)
```

    Call:
    glm(formula = ElevatedBP ~ BMI + Age + Sex + Smoke100, family = binomial,
        data = train_data)

    Coefficients:
                 Estimate Std. Error z value Pr(>|z|)
    (Intercept) -3.809008   0.173163 -21.997  < 2e-16 ***
    BMI          0.035418   0.004438   7.981 1.45e-15 ***
    Age          0.039382   0.001843  21.372  < 2e-16 ***
    Sexmale      0.470890   0.060273   7.813 5.60e-15 ***
    Smoke100Yes  0.033191   0.060216   0.551    0.581
    ---
    Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1

    (Dispersion parameter for binomial family taken to be 1)

        Null deviance: 7229.5  on 5557  degrees of freedom
    Residual deviance: 6615.8  on 5553  degrees of freedom
    AIC: 6625.8

    Number of Fisher Scoring iterations: 4

### Participant-Level Cross-Validation

Code

``` r

set.seed(260)

train_participants <- unique(
  train_data[, c("ID", "ElevatedBP")]
)

train_participants$Fold <- NA_integer_

for (outcome in c(0, 1)) {
  idx <- which(train_participants$ElevatedBP == outcome)

  train_participants$Fold[idx] <- sample(
    rep(1:5, length.out = length(idx))
  )
}

train_data$Fold <- train_participants$Fold[
  match(train_data$ID, train_participants$ID)
]

# Check participant-level fold distribution
table(
  train_participants$Fold,
  train_participants$ElevatedBP
)
```

          0   1
      1 454 255
      2 453 255
      3 453 254
      4 453 254
      5 453 254

Code

``` r

# Check record-level fold distribution
table(train_data$Fold, train_data$ElevatedBP)
```

          0   1
      1 734 397
      2 706 392
      3 695 395
      4 723 389
      5 728 399

Code

``` r

# Verify that each participant belongs to only one fold
all(tapply(
  train_data$Fold,
  train_data$ID,
  function(x) length(unique(x)) == 1
))
```

    [1] TRUE

### Random Forest Hyperparameter Tuning

Code

``` r

library(randomForest)
```

    randomForest 4.7-1.2

    Type rfNews() to see new features/changes/bug fixes.

    Attaching package: 'randomForest'

    The following object is masked from 'package:ggplot2':

        margin

Code

``` r

library(pROC)
```

    Type 'citation("pROC")' for a citation.

    Attaching package: 'pROC'

    The following objects are masked from 'package:stats':

        cov, smooth, var

Code

``` r

set.seed(260)

mtry_values <- 1:4

cv_results <- expand.grid(
  mtry = mtry_values,
  Fold = 1:5
)

cv_results$AUC <- NA_real_

for (i in seq_len(nrow(cv_results))) {

  k <- cv_results$Fold[i]
  m <- cv_results$mtry[i]

  cv_train <- subset(train_data, Fold != k)
  cv_valid <- subset(train_data, Fold == k)

  rf_cv <- randomForest(
    factor(ElevatedBP) ~ BMI + Age + Sex + Smoke100,
    data = cv_train,
    ntree = 500,
    mtry = m
  )

  cv_prob <- predict(
    rf_cv,
    newdata = cv_valid,
    type = "prob"
  )[, "1"]

  cv_results$AUC[i] <- as.numeric(
    auc(
      roc(
        cv_valid$ElevatedBP,
        cv_prob,
        levels = c(0, 1),
        direction = "<",
        quiet = TRUE
      )
    )
  )
}

cv_results
```

       mtry Fold       AUC
    1     1    1 0.6651075
    2     2    1 0.6538154
    3     3    1 0.6308159
    4     4    1 0.6323413
    5     1    2 0.6449186
    6     2    2 0.6433070
    7     3    2 0.6231156
    8     4    2 0.6093398
    9     1    3 0.7064621
    10    2    3 0.6850269
    11    3    3 0.6627010
    12    4    3 0.6537055
    13    1    4 0.7137712
    14    2    4 0.6881585
    15    3    4 0.6450451
    16    4    4 0.6427411
    17    1    5 0.6889683
    18    2    5 0.6579223
    19    3    5 0.6199771
    20    4    5 0.6153313

Code

``` r

cv_summary <- aggregate(
  AUC ~ mtry,
  data = cv_results,
  FUN = mean
)

cv_summary$SD <- aggregate(
  AUC ~ mtry,
  data = cv_results,
  FUN = sd
)$AUC

knitr::kable(
  cv_summary,
  digits = 4,
  caption = "Random Forest performance across five cross-validation folds."
)
```

| mtry |    AUC |     SD |
|-----:|-------:|-------:|
|    1 | 0.6838 | 0.0287 |
|    2 | 0.6656 | 0.0199 |
|    3 | 0.6363 | 0.0176 |
|    4 | 0.6307 | 0.0185 |

Random Forest performance across five cross-validation folds. {.table
.caption-top}

Code

``` r

best_mtry <- cv_summary$mtry[
  which.max(cv_summary$AUC)
]

best_mtry
```

    [1] 1

Among the four values of `mtry` examined, `mtry = 1` achieved the
highest mean cross-validation ROC-AUC (0.6838). This value was selected
for the final Random Forest model. Hyperparameter selection was based
entirely on the training data.

### Final Random Forest Model

Code

``` r

set.seed(260)

rf_pred <- randomForest(
  factor(ElevatedBP) ~ BMI + Age + Sex + Smoke100,
  data = train_data,
  ntree = 500,
  mtry = best_mtry
)

rf_pred
```

    Call:
     randomForest(formula = factor(ElevatedBP) ~ BMI + Age + Sex +      Smoke100, data = train_data, ntree = 500, mtry = best_mtry)
                   Type of random forest: classification
                         Number of trees: 500
    No. of variables tried at each split: 1

            OOB estimate of  error rate: 34.26%
    Confusion matrix:
         0  1 class.error
    0 3555 31  0.00864473
    1 1873 99  0.94979716

### Out-of-Fold Predictions

Code

``` r

set.seed(260)

oof_logit <- rep(NA_real_, nrow(train_data))
oof_rf <- rep(NA_real_, nrow(train_data))

for (k in 1:5) {

  valid_idx <- which(train_data$Fold == k)

  cv_train <- train_data[-valid_idx, ]
  cv_valid <- train_data[valid_idx, ]

  # Logistic Regression
  logit_cv <- glm(
    ElevatedBP ~ BMI + Age + Sex + Smoke100,
    data = cv_train,
    family = binomial
  )

  oof_logit[valid_idx] <- predict(
    logit_cv,
    newdata = cv_valid,
    type = "response"
  )

  # Random Forest
  rf_cv <- randomForest(
    factor(ElevatedBP) ~ BMI + Age + Sex + Smoke100,
    data = cv_train,
    ntree = 500,
    mtry = best_mtry
  )

  oof_rf[valid_idx] <- predict(
    rf_cv,
    newdata = cv_valid,
    type = "prob"
  )[, "1"]
}

# Verify completeness
sum(is.na(oof_logit))
```

    [1] 0

Code

``` r

sum(is.na(oof_rf))
```

    [1] 0

Code

``` r

summary(oof_logit)
```

       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
    0.07873 0.22537 0.33899 0.35485 0.47099 0.78817 

Code

``` r

summary(oof_rf)
```

       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
     0.0000  0.0160  0.0760  0.1367  0.2360  0.5580 

### Classification Threshold Selection

Code

``` r

logit_threshold <- select_threshold(
  train_data$ElevatedBP,
  oof_logit
)

rf_threshold <- select_threshold(
  train_data$ElevatedBP,
  oof_rf
)

logit_threshold
```

      threshold sensitivity specificity
    1 0.3153165   0.7489858   0.5655326

Code

``` r

rf_threshold
```

      threshold sensitivity specificity
    1     0.049   0.7626775   0.5206358

Code

``` r

threshold_table <- rbind(
  cbind(Model = "Logistic Regression", logit_threshold),
  cbind(Model = "Random Forest", rf_threshold)
)

knitr::kable(
  threshold_table,
  digits = 4,
  row.names = FALSE,
  caption = "Classification thresholds selected using out-of-fold predictions."
)
```

| Model               | threshold | sensitivity | specificity |
|:--------------------|----------:|------------:|------------:|
| Logistic Regression |    0.3153 |      0.7490 |      0.5655 |
| Random Forest       |    0.0490 |      0.7627 |      0.5206 |

Classification thresholds selected using out-of-fold predictions.
{.table .caption-top}

Classification thresholds were selected by maximizing the Youden Index
using out-of-fold predictions from the training data. The selected
thresholds were 0.3153 for Logistic Regression and 0.0490 for Random
Forest. These thresholds were held fixed for subsequent evaluation on
the test set.

## Model Evaluation

### Test Set Predictions

Code

``` r

test_data$LogitProb <- predict(
  logit_pred,
  newdata = test_data,
  type = "response"
)

test_data$RFProb <- predict(
  rf_pred,
  newdata = test_data,
  type = "prob"
)[, "1"]

summary(test_data$LogitProb)
```

       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
    0.08546 0.21724 0.31291 0.34255 0.45993 0.77622 

Code

``` r

summary(test_data$RFProb)
```

       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
     0.0000  0.0080  0.0560  0.1223  0.2000  0.5780 

### Classification Metrics

### Overall Model Performance

Code

``` r

logit_metrics <- evaluate_model(
  test_data$ElevatedBP,
  test_data$LogitProb,
  logit_threshold$threshold
)

rf_metrics <- evaluate_model(
  test_data$ElevatedBP,
  test_data$RFProb,
  rf_threshold$threshold
)

performance_table <- rbind(
  cbind(Model = "Logistic Regression", logit_metrics),
  cbind(Model = "Random Forest", rf_metrics)
)

knitr::kable(
  performance_table,
  digits = 4,
  row.names = FALSE,
  caption = "Table 3. Predictive performance on the held-out test set."
)
```

| Model               |    AUC | Accuracy | Sensitivity | Specificity |    FNR |  Brier |
|:--------------------|-------:|---------:|------------:|------------:|-------:|-------:|
| Logistic Regression | 0.7222 |   0.6319 |      0.6845 |      0.6045 | 0.3155 | 0.1974 |
| Random Forest       | 0.6913 |   0.6157 |      0.6974 |      0.5732 | 0.3026 | 0.2608 |

Table 3. Predictive performance on the held-out test set. {.table
.caption-top}

Logistic Regression achieved a higher ROC-AUC than Random Forest (0.7222
versus 0.6913). It also achieved higher accuracy and specificity and a
lower Brier score. Random Forest had slightly higher sensitivity and a
lower false negative rate.

These results indicate that the model with better overall discrimination
does not necessarily achieve a lower false negative rate at the selected
classification threshold.

### ROC Curves

Code

``` r

roc_logit <- pROC::roc(
  test_data$ElevatedBP,
  test_data$LogitProb,
  levels = c(0, 1),
  direction = "<",
  quiet = TRUE
)

roc_rf <- pROC::roc(
  test_data$ElevatedBP,
  test_data$RFProb,
  levels = c(0, 1),
  direction = "<",
  quiet = TRUE
)

pROC::ggroc(
  list(
    "Logistic Regression" = roc_logit,
    "Random Forest" = roc_rf
  ),
  legacy.axes = TRUE,
  linewidth = 1
) +
  geom_abline(
    intercept = 0,
    slope = 1,
    linetype = "dashed",
    color = "gray60"
  ) +
  scale_color_manual(
    values = c("#4E79A7", "#E15759")
  ) +
  labs(
    title = "ROC Curves on the Held-Out Test Set",
    x = "False Positive Rate",
    y = "True Positive Rate",
    color = "Model"
  ) +
  coord_equal() +
  theme_minimal()
```

![](nhanes_analysis_files/figure-html/unnamed-chunk-27-1.png)

Both models achieved discrimination above the random classification
benchmark. Logistic Regression achieved a higher ROC-AUC than Random
Forest, although the two ROC curves crossed at several points. This
indicates that their relative classification performance varies across
decision thresholds.

### Model Calibration

Code

``` r

calibration_data <- rbind(
  calibration_summary(
    test_data$ElevatedBP,
    test_data$LogitProb,
    "Logistic Regression"
  ),
  calibration_summary(
    test_data$ElevatedBP,
    test_data$RFProb,
    "Random Forest"
  )
)

ggplot(
  calibration_data,
  aes(x = Predicted, y = Actual, color = Model)
) +
  geom_abline(
    intercept = 0,
    slope = 1,
    linetype = "dashed",
    color = "gray60"
  ) +
  geom_point(size = 2.5) +
  geom_line(linewidth = 0.8) +
  scale_color_manual(
    values = c("#4E79A7", "#E15759")
  ) +
  labs(
    title = "Calibration of Predicted Probabilities",
    x = "Mean Predicted Probability",
    y = "Observed Outcome Proportion",
    color = "Model"
  ) +
  coord_equal(xlim = c(0, 1), ylim = c(0, 1)) +
  theme_minimal()
```

![](nhanes_analysis_files/figure-html/unnamed-chunk-28-1.png)

The calibration plot shows that Logistic Regression generally produces
predicted probabilities closer to the observed outcome proportions.
Random Forest tends to underestimate the probability of elevated
measured blood pressure across much of its prediction range. This
pattern is consistent with its higher Brier score on the test set.

## Subgroup Performance

### Subgroup Evaluation Function

Code

``` r

evaluate_subgroups <- function(
    data, group_var, prob_var, threshold, model_name) {

  groups <- split(data, data[[group_var]])

  results <- lapply(names(groups), function(g) {

    d <- groups[[g]]

    metrics <- evaluate_model(
      d$ElevatedBP,
      d[[prob_var]],
      threshold
    )

    data.frame(
      Model = model_name,
      Group = g,
      Records = nrow(d),
      Participants = length(unique(d$ID)),
      Positive = sum(d$ElevatedBP == 1),
      Prevalence = mean(d$ElevatedBP),
      metrics
    )
  })

  do.call(rbind, results)
}
```

### Performance by Sex

Code

``` r

sex_performance <- rbind(
  evaluate_subgroups(
    test_data, "Sex", "LogitProb",
    logit_threshold$threshold,
    "Logistic Regression"
  ),
  evaluate_subgroups(
    test_data, "Sex", "RFProb",
    rf_threshold$threshold,
    "Random Forest"
  )
)

knitr::kable(
  sex_performance,
  digits = 4,
  row.names = FALSE,
  caption = "Table 4. Model performance by sex."
)
```

| Model | Group | Records | Participants | Positive | Prevalence | AUC | Accuracy | Sensitivity | Specificity | FNR | Brier |
|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Logistic Regression | female | 695 | 450 | 197 | 0.2835 | 0.7567 | 0.6791 | 0.6041 | 0.7088 | 0.3959 | 0.1711 |
| Logistic Regression | male | 666 | 436 | 269 | 0.4039 | 0.6679 | 0.5826 | 0.7435 | 0.4736 | 0.2565 | 0.2248 |
| Random Forest | female | 695 | 450 | 197 | 0.2835 | 0.7347 | 0.6619 | 0.6650 | 0.6606 | 0.3350 | 0.2076 |
| Random Forest | male | 666 | 436 | 269 | 0.4039 | 0.6428 | 0.5676 | 0.7212 | 0.4635 | 0.2788 | 0.3164 |

Table 4. Model performance by sex. {.table .caption-top
style="width:100%;"}

Both models achieved higher ROC-AUC among females than males. However,
females had higher false negative rates under the selected
classification thresholds.

The difference in false negative rates between females and males was
13.94 percentage points for Logistic Regression and 5.62 percentage
points for Random Forest. Although Logistic Regression achieved better
overall discrimination, Random Forest showed a smaller difference in
false negative rates between the two groups.

### Performance by Age Group

Code

``` r

age_performance <- rbind(
  evaluate_subgroups(
    test_data, "AgeGroup", "LogitProb",
    logit_threshold$threshold,
    "Logistic Regression"
  ),
  evaluate_subgroups(
    test_data, "AgeGroup", "RFProb",
    rf_threshold$threshold,
    "Random Forest"
  )
)

knitr::kable(
  age_performance,
  digits = 4,
  row.names = FALSE,
  caption = "Table 5. Model performance by age group."
)
```

| Model | Group | Records | Participants | Positive | Prevalence | AUC | Accuracy | Sensitivity | Specificity | FNR | Brier |
|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Logistic Regression | 20–39 | 524 | 344 | 99 | 0.1889 | 0.7427 | 0.8015 | 0.0606 | 0.9741 | 0.9394 | 0.1425 |
| Logistic Regression | 40–59 | 516 | 318 | 208 | 0.4031 | 0.7001 | 0.5446 | 0.7404 | 0.4123 | 0.2596 | 0.2198 |
| Logistic Regression | 60+ | 321 | 224 | 159 | 0.4953 | 0.5710 | 0.4953 | 1.0000 | 0.0000 | 0.0000 | 0.2510 |
| Random Forest | 20–39 | 524 | 344 | 99 | 0.1889 | 0.7014 | 0.7538 | 0.2828 | 0.8635 | 0.7172 | 0.1759 |
| Random Forest | 40–59 | 516 | 318 | 208 | 0.4031 | 0.6212 | 0.5543 | 0.6779 | 0.4708 | 0.3221 | 0.3336 |
| Random Forest | 60+ | 321 | 224 | 159 | 0.4953 | 0.5419 | 0.4891 | 0.9811 | 0.0062 | 0.0189 | 0.2826 |

Table 5. Model performance by age group. {.table .caption-top}

Both models showed substantial differences in sensitivity and false
negative rates across age groups. The highest false negative rates were
observed in the 20–39 age group.

Logistic Regression achieved an accuracy of 0.8015 in this age group but
missed 93.94% of positive records. In the 60+ age group, it classified
all records as positive, resulting in a sensitivity of 1 and a
specificity of 0.

These findings indicate that overall accuracy and discrimination may not
adequately describe classification performance across age groups.

### False Negative Rates by Sex

Code

``` r

ggplot(
  sex_performance,
  aes(x = Group, y = FNR, fill = Model)
) +
  geom_col(position = "dodge", width = 0.65) +
  scale_y_continuous(
    labels = scales::label_percent(),
    limits = c(0, 1)
  ) +
  scale_fill_manual(
    values = c("#4E79A7", "#E15759")
  ) +
  labs(
    title = "False Negative Rates by Sex",
    x = "Sex",
    y = "False Negative Rate",
    fill = "Model"
  ) +
  theme_minimal()
```

![](nhanes_analysis_files/figure-html/unnamed-chunk-32-1.png)

### False Negative Rates by Age Group

Code

``` r

ggplot(
  age_performance,
  aes(x = Group, y = FNR, fill = Model)
) +
  geom_col(position = "dodge", width = 0.65) +
  scale_y_continuous(
    labels = scales::label_percent(),
    limits = c(0, 1)
  ) +
  scale_fill_manual(
    values = c("#4E79A7", "#E15759")
  ) +
  labs(
    title = "False Negative Rates by Age Group",
    x = "Age Group",
    y = "False Negative Rate",
    fill = "Model"
  ) +
  theme_minimal()
```

![](nhanes_analysis_files/figure-html/unnamed-chunk-33-1.png)

## Model Interpretability

### Logistic Regression Predictor Importance

Code

``` r

X <- model.matrix(
  ~ BMI + Age + Sex + Smoke100,
  data = train_data
)[, -1, drop = FALSE]

predictor_sd <- apply(X, 2, sd)

standardized_beta <- coef(logit_pred)[-1] * predictor_sd

logit_importance <- data.frame(
  Predictor = names(standardized_beta),
  Coefficient = standardized_beta,
  Importance = abs(standardized_beta)
)

logit_importance <- logit_importance[
  order(-logit_importance$Importance), 
]

knitr::kable(
  logit_importance,
  digits = 4,
  row.names = FALSE,
  caption = "Table 6. Standardized Logistic Regression coefficients."
)
```

| Predictor   | Coefficient | Importance |
|:------------|------------:|-----------:|
| Age         |      0.6659 |     0.6659 |
| BMI         |      0.2369 |     0.2369 |
| Sexmale     |      0.2355 |     0.2355 |
| Smoke100Yes |      0.0165 |     0.0165 |

Table 6. Standardized Logistic Regression coefficients. {.table
.caption-top}

### Random Forest Predictor Importance

Code

``` r

set.seed(260)

predictors <- c("BMI", "Age", "Sex", "Smoke100")

baseline_auc <- rf_metrics$AUC

test_participants <- test_data[
  !duplicated(test_data$ID),
  c("ID", predictors)
]

permutation_results <- sapply(predictors, function(v) {

  replicate(30, {

    permuted_data <- test_data

    shuffled_values <- sample(test_participants[[v]])

    permuted_data[[v]] <- shuffled_values[
      match(permuted_data$ID, test_participants$ID)
    ]

    permuted_prob <- predict(
      rf_pred,
      newdata = permuted_data,
      type = "prob"
    )[, "1"]

    permuted_auc <- as.numeric(
      pROC::auc(
        pROC::roc(
          permuted_data$ElevatedBP,
          permuted_prob,
          levels = c(0, 1),
          direction = "<",
          quiet = TRUE
        )
      )
    )

    baseline_auc - permuted_auc
  })
})

rf_importance <- data.frame(
  Predictor = predictors,
  Importance = colMeans(permutation_results),
  SD = apply(permutation_results, 2, sd)
)

rf_importance <- rf_importance[
  order(-rf_importance$Importance),
]

knitr::kable(
  rf_importance,
  digits = 4,
  row.names = FALSE,
  caption = "Table 7. Random Forest permutation importance based on ROC-AUC."
)
```

| Predictor | Importance |     SD |
|:----------|-----------:|-------:|
| Age       |     0.1586 | 0.0189 |
| BMI       |     0.0233 | 0.0086 |
| Sex       |     0.0138 | 0.0063 |
| Smoke100  |    -0.0013 | 0.0064 |

Table 7. Random Forest permutation importance based on ROC-AUC. {.table
.caption-top}

Both models produced the same ranking of predictor importance, with age
ranked first, followed by BMI, sex, and smoking history. BMI and sex had
similar standardized coefficients in Logistic Regression, while age
produced the largest decrease in ROC-AUC when permuted in Random Forest.

Smoking history had relatively low importance in both models. The
slightly negative permutation importance for smoking history suggests
that permuting this variable did not reduce predictive discrimination on
the test set.

The rankings are consistent across the two models, although the
importance measures represent different quantities and are not directly
comparable.

### Predictor Importance Comparison

Code

``` r

logit_plot_data <- data.frame(
  Predictor = c("Age", "BMI", "Sex", "Smoking history"),
  Importance = logit_importance$Importance,
  Model = "Logistic Regression"
)

rf_plot_data <- data.frame(
  Predictor = c("Age", "BMI", "Sex", "Smoking history"),
  Importance = rf_importance$Importance,
  Model = "Random Forest"
)

importance_data <- rbind(
  logit_plot_data,
  rf_plot_data
)

importance_data$Predictor <- factor(
  importance_data$Predictor,
  levels = c("Smoking history", "Sex", "BMI", "Age")
)

ggplot(
  importance_data,
  aes(x = Importance, y = Predictor, fill = Model)
) +
  geom_col(width = 0.65) +
  geom_vline(xintercept = 0, color = "gray60") +
  facet_wrap(~ Model, scales = "free_x") +
  scale_fill_manual(
    values = c("#4E79A7", "#E15759")
  ) +
  labs(
    title = "Predictor Importance Across Models",
    subtitle = "Absolute standardized coefficients and permutation-based AUC decrease",
    x = "Importance",
    y = NULL
  ) +
  theme_minimal() +
  theme(legend.position = "none")
```

![](nhanes_analysis_files/figure-html/unnamed-chunk-36-1.png)

## Uncertainty Analysis

### Participant-Level Bootstrap

### Overall Performance Differences

Code

``` r

set.seed(260)

B <- 1000

boot_results <- replicate(B, {

  d <- bootstrap_clusters(test_data, "ID")

  logit <- evaluate_model(
    d$ElevatedBP,
    d$LogitProb,
    logit_threshold$threshold
  )

  rf <- evaluate_model(
    d$ElevatedBP,
    d$RFProb,
    rf_threshold$threshold
  )

  c(
    Logit_AUC = logit$AUC,
    RF_AUC = rf$AUC,
    AUC_Difference = logit$AUC - rf$AUC,
    FNR_Difference = logit$FNR - rf$FNR,
    Brier_Difference = logit$Brier - rf$Brier
  )
})

boot_results <- as.data.frame(t(boot_results))
```

Code

``` r

observed_results <- c(
  Logit_AUC = logit_metrics$AUC,
  RF_AUC = rf_metrics$AUC,
  AUC_Difference = logit_metrics$AUC - rf_metrics$AUC,
  FNR_Difference = logit_metrics$FNR - rf_metrics$FNR,
  Brier_Difference = logit_metrics$Brier - rf_metrics$Brier
)

bootstrap_ci <- data.frame(
  Metric = names(observed_results),
  Estimate = as.numeric(observed_results),
  Lower95CI = sapply(
    boot_results, quantile, probs = 0.025,
    na.rm = TRUE
  ),
  Upper95CI = sapply(
    boot_results, quantile, probs = 0.975,
    na.rm = TRUE
  )
)

knitr::kable(
  bootstrap_ci,
  digits = 4,
  row.names = FALSE,
  caption = "Table 8. Participant-level bootstrap confidence intervals for model performance."
)
```

| Metric           | Estimate | Lower95CI | Upper95CI |
|:-----------------|---------:|----------:|----------:|
| Logit_AUC        |   0.7222 |    0.6856 |    0.7610 |
| RF_AUC           |   0.6913 |    0.6488 |    0.7302 |
| AUC_Difference   |   0.0309 |    0.0093 |    0.0518 |
| FNR_Difference   |   0.0129 |   -0.0371 |    0.0585 |
| Brier_Difference |  -0.0635 |   -0.0820 |   -0.0459 |

Table 8. Participant-level bootstrap confidence intervals for model
performance. {.table .caption-top}

Participant-level bootstrap confidence intervals supported the
difference in discrimination between the two models. The difference in
ROC-AUC was 0.0309 (95% CI: 0.0093–0.0518), while the difference in
Brier score was −0.0635 (95% CI: −0.0820 to −0.0459).

Although Random Forest had a slightly lower overall false negative rate,
the confidence interval for the difference included zero. These
intervals reflect test sample uncertainty with the fitted models and
classification thresholds held fixed.

### Subgroup Performance Differences

Code

``` r

calculate_fnr <- function(actual, prob, threshold) {
  positive <- actual == 1

  if (sum(positive) == 0) {
    return(NA_real_)
  }

  mean(prob[positive] < threshold)
}

calculate_fnr_gaps <- function(data, prob_var, threshold) {

  female <- subset(data, Sex == "female")
  male <- subset(data, Sex == "male")

  young <- subset(data, AgeGroup == "20–39")
  older <- subset(data, AgeGroup == "60+")

  c(
    Sex_Gap =
      calculate_fnr(female$ElevatedBP, female[[prob_var]], threshold) -
      calculate_fnr(male$ElevatedBP, male[[prob_var]], threshold),

    Age_Gap =
      calculate_fnr(young$ElevatedBP, young[[prob_var]], threshold) -
      calculate_fnr(older$ElevatedBP, older[[prob_var]], threshold)
  )
}
```

Code

``` r

set.seed(260)

boot_gaps <- replicate(1000, {

  d <- bootstrap_clusters(test_data, "ID")

  lg <- calculate_fnr_gaps(
    d, "LogitProb", logit_threshold$threshold
  )

  rf <- calculate_fnr_gaps(
    d, "RFProb", rf_threshold$threshold
  )

  c(
    Logit_Sex_Gap = unname(lg["Sex_Gap"]),
    RF_Sex_Gap = unname(rf["Sex_Gap"]),
    Logit_Age_Gap = unname(lg["Age_Gap"]),
    RF_Age_Gap = unname(rf["Age_Gap"]),
    Sex_Gap_Difference = unname(lg["Sex_Gap"] - rf["Sex_Gap"]),
    Age_Gap_Difference = unname(lg["Age_Gap"] - rf["Age_Gap"])
  )
})

boot_gaps <- as.data.frame(t(boot_gaps))
```

Code

``` r

lg <- calculate_fnr_gaps(
  test_data, "LogitProb", logit_threshold$threshold
)

rf <- calculate_fnr_gaps(
  test_data, "RFProb", rf_threshold$threshold
)

observed_gaps <- c(
  lg["Sex_Gap"],
  rf["Sex_Gap"],
  lg["Age_Gap"],
  rf["Age_Gap"],
  lg["Sex_Gap"] - rf["Sex_Gap"],
  lg["Age_Gap"] - rf["Age_Gap"]
)

gap_ci <- data.frame(
  Metric = names(boot_gaps),
  Estimate = as.numeric(observed_gaps),
  Lower95CI = sapply(
    boot_gaps, quantile, probs = 0.025, na.rm = TRUE
  ),
  Upper95CI = sapply(
    boot_gaps, quantile, probs = 0.975, na.rm = TRUE
  ),
  row.names = NULL
)

knitr::kable(
  gap_ci,
  digits = 4,
  row.names = FALSE,
  caption = "Table 9. Participant-level bootstrap confidence intervals for subgroup false negative rate differences."
)
```

| Metric             | Estimate | Lower95CI | Upper95CI |
|:-------------------|---------:|----------:|----------:|
| Logit_Sex_Gap      |   0.1394 |    0.0120 |    0.2604 |
| RF_Sex_Gap         |   0.0562 |   -0.0711 |    0.1793 |
| Logit_Age_Gap      |   0.9394 |    0.8778 |    0.9880 |
| RF_Age_Gap         |   0.6983 |    0.5791 |    0.8132 |
| Sex_Gap_Difference |   0.0832 |   -0.0098 |    0.1800 |
| Age_Gap_Difference |   0.2411 |    0.1277 |    0.3613 |

Table 9. Participant-level bootstrap confidence intervals for subgroup
false negative rate differences. {.table .caption-top}

The participant-level bootstrap results showed substantial differences
in false negative rates between the youngest and oldest age groups for
both models. The age-related difference was larger for Logistic
Regression than for Random Forest, with a between-model difference of
0.2411 (95% CI: 0.1277–0.3613).

Random Forest also showed a smaller observed difference in false
negative rates between females and males. However, the confidence
interval for the between-model difference included zero.

These results suggest that better overall discrimination does not
necessarily correspond to smaller differences in classification errors
across demographic groups.

## Sensitivity Analysis

Code

``` r

estimate_bmi_or <- function(d) {

  fit <- glm(
    ElevatedBP ~ BMI + Age + Sex + Smoke100,
    data = d,
    family = binomial
  )

  robust_vcov <- sandwich::vcovCL(
    fit,
    cluster = d$ID
  )

  beta <- coef(fit)["BMI"]
  se <- sqrt(diag(robust_vcov))["BMI"]

  data.frame(
    Records = nrow(d),
    Participants = length(unique(d$ID)),
    OR = exp(beta),
    Lower95CI = exp(beta - 1.96 * se),
    Upper95CI = exp(beta + 1.96 * se)
  )
}
```

Code

``` r

sensitivity_table <- rbind(
  cbind(
    Analysis = "Primary analysis",
    estimate_bmi_or(nhanes_complete)
  ),
  cbind(
    Analysis = "Exclude zero diastolic BP",
    estimate_bmi_or(
      subset(nhanes_complete, BPDiaAve > 0)
    )
  ),
  cbind(
    Analysis = "Exclude BMI > 60",
    estimate_bmi_or(
      subset(nhanes_complete, BMI <= 60)
    )
  ),
  cbind(
    Analysis = "Exclude both",
    estimate_bmi_or(
      subset(
        nhanes_complete,
        BPDiaAve > 0 & BMI <= 60
      )
    )
  )
)

knitr::kable(
  sensitivity_table,
  digits = 4,
  row.names = FALSE,
  caption = "Table 10. Sensitivity analysis of the adjusted BMI odds ratio."
)
```

| Analysis                  | Records | Participants |     OR | Lower95CI | Upper95CI |
|:--------------------------|--------:|-------------:|-------:|----------:|----------:|
| Primary analysis          |    6919 |         4424 | 1.0405 |    1.0286 |    1.0524 |
| Exclude zero diastolic BP |    6896 |         4403 | 1.0407 |    1.0288 |    1.0527 |
| Exclude BMI \> 60         |    6905 |         4412 | 1.0427 |    1.0305 |    1.0551 |
| Exclude both              |    6882 |         4391 | 1.0429 |    1.0307 |    1.0554 |

Table 10. Sensitivity analysis of the adjusted BMI odds ratio. {.table
.caption-top}

The adjusted BMI odds ratio remained similar across the four analysis
samples, ranging from 1.0405 to 1.0429. Excluding records with zero
diastolic blood pressure or BMI greater than 60 did not substantially
change the estimated association. These results suggest that the primary
association was not strongly influenced by these observations.

## Discussion

Higher BMI was associated with higher odds of elevated measured blood
pressure after adjusting for age, sex, and smoking history. This
association remained similar across the sensitivity analyses.

Logistic Regression achieved better overall discrimination and a lower
Brier score than Random Forest. However, Random Forest had a slightly
lower observed false negative rate. The bootstrap confidence interval
for the difference in overall false negative rates included zero.

Both models showed differences in classification errors across age and
sex groups. The age-related difference in false negative rates was
larger for Logistic Regression than for Random Forest, despite its
higher overall ROC-AUC.

Age was ranked as the most important predictor in both models, followed
by BMI, sex, and smoking history. The consistent predictor rankings
suggest that the models relied on similar variables, although their
predicted probabilities and classification errors differed.

## Limitations

The NHANES dataset was resampled for educational purposes and contains
repeated participant IDs. Although participant-level data splitting and
clustered uncertainty estimation were used, these methods do not fully
account for the original complex survey design.

The outcome was defined using available blood-pressure measurements
rather than a clinical diagnosis of hypertension. Medication use and
other potentially relevant predictors were not included.

The analysis was restricted to complete records. Differences between
included and excluded participants may affect the results.

Model performance was evaluated using a single held-out test set. The
bootstrap confidence intervals account for test sample uncertainty but
not the full uncertainty associated with model training and
hyperparameter selection.

Finally, differences in subgroup prediction errors describe one aspect
of predictive fairness and do not establish whether either model is fair
in a broader social or ethical sense.

## Conclusion

BMI was positively associated with elevated measured blood pressure
after adjusting for the selected covariates. Logistic Regression
achieved better overall discrimination and probability prediction than
Random Forest, but it also showed a larger difference in false negative
rates between the youngest and oldest age groups.

These findings illustrate the importance of evaluating discrimination,
calibration, and subgroup classification errors together rather than
relying on overall predictive performance alone.

## AI Use Disclosure

I used ChatGPT (GPT-6.2) as a supplementary tool to check grammar and
spelling, obtain R code examples, understand statistical methods,
troubleshoot error messages, and review the interpretation and
presentation of my analysis results.

Examples of prompts, translated or summarized in English, include:

- “How can I use
  [`complete.cases()`](https://rdrr.io/r/stats/complete.cases.html) to
  identify records with missing values?”
- “Can you provide an R code template for calculating cluster-robust
  standard errors using
  [`sandwich::vcovCL()`](https://zeileis.codeberg.page/sandwich/reference/vcovCL.html)?”
- “How can I check whether the same participant ID appears in both the
  training and test sets?”
- “What does the `mtry` parameter in Random Forest represent?”
- “How do I use
  [`pROC::coords()`](https://rdrr.io/pkg/pROC/man/coords.html) to select
  a classification threshold based on the Youden Index?”
- “Why does R return the error `object 'bootstrap_ci' not found`, and
  how can I resolve it?”
- “How should I interpret a confidence interval that includes zero?”
- “Please check my results section for grammatical and spelling errors
  without changing my original wording.”

Through this analysis, I learned how repeated participant records can
affect statistical inference and model validation. I developed a better
understanding of participant-level cross-validation, cluster-robust
standard errors, and bootstrap confidence intervals. I also learned that
a model with higher overall accuracy or ROC-AUC may still have higher
false negative rates within specific demographic groups.

The R code was executed in RStudio, and the reported results were
checked against the corresponding outputs.

Roka, Ranjana, Akihiko Michimi, and Gretchen Macy. 2015. “Associations
Between Hypertension and Body Mass Index and Waist Circumference in u.s.
Adults: A Comparative Analysis by Gender.” *High Blood Pressure &
Cardiovascular Prevention* 22 (3): 265–73.
<https://doi.org/10.1007/s40292-015-0106-3>.
