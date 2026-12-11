<div id="main" class="col-md-9" role="main">

# Geographic Patterns and Prediction of Firearm Mortality in the United States

<div class="section level2">

## Abstract

Firearm mortality varies across geographic regions and over time. This
analysis describes 612 state-year records from 51 geographic units and
compares Logistic Regression and Random Forest in identifying relatively
high mortality using calendar year and Census region. The South had the
highest average state-level mortality rate, and the Northeast had the
lowest. On 12 held-out geographic units, Logistic Regression achieved a
higher ROC-AUC (0.8184 versus 0.7785), while Random Forest had a lower
false negative rate (0.1270 versus 0.3016). Classification errors varied
across regions, although the small number of held-out geographic units
limits interpretation. These results illustrate the importance of
evaluating discrimination, calibration, and regional classification
errors together.

</div>

<div class="section level2">

## Introduction

This analysis examines geographic and temporal variation in firearm
mortality across U.S. states. Previous research has documented
differences in firearm mortality across geographic regions and over time
([Rees et al. 2022](#ref-Rees2022)).

I will compare Logistic Regression and Random Forest in identifying
state-years with relatively high firearm mortality rates, with
particular attention to discrimination, calibration, and differences in
classification errors across Census regions.

</div>

<div class="section level2">

## Data Source

The analysis uses the `cdcfiremort` dataset provided in the BST260
`finalproject` R package, derived from [CDC/NCHS firearm mortality
statistics](https://www.cdc.gov/nchs/state-stats/deaths/firearms.html).

The dataset contains 612 observations representing the 50 U.S. states
and Washington, D.C., across 12 observed years: 2005 and 2014–2024. Each
observation represents one state-year and includes the firearm mortality
rate and number of firearm-related deaths.

</div>

<div class="section level2">

## Data Preparation

<div class="cell">

Code

<div id="cb1" class="sourceCode cell-code">

``` r
library(finalproject)

data("cdcfiremort", package = "finalproject")

cdc_data <- cdcfiremort

dim(cdc_data)
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 612   5

</div>

Code

<div id="cb3" class="sourceCode cell-code">

``` r
str(cdc_data)
```

</div>

<div class="cell-output cell-output-stdout">

    'data.frame':   612 obs. of  5 variables:
     $ YEAR      : int  2024 2024 2024 2024 2024 2024 2024 2024 2024 2024 ...
     $ Location  : chr  "Alabama" "Alaska" "Arizona" "Arkansas" ...
     $ Death.Rate: num  23.7 24.4 16.9 20.6 7 15.3 5.8 11.8 19.7 12.7 ...
     $ Deaths.   : int  1212 182 1331 638 2853 961 224 123 148 3191 ...
     $ URL       : chr  "/nchs/state-stats/states/al.html" "/nchs/state-stats/states/ak.html" "/nchs/state-stats/states/az.html" "/nchs/state-stats/states/ar.html" ...

</div>

Code

<div id="cb5" class="sourceCode cell-code">

``` r
sort(unique(cdc_data$YEAR))
```

</div>

<div class="cell-output cell-output-stdout">

     [1] 2005 2014 2015 2016 2017 2018 2019 2020 2021 2022 2023 2024

</div>

Code

<div id="cb7" class="sourceCode cell-code">

``` r
length(unique(cdc_data$Location))
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 51

</div>

Code

<div id="cb9" class="sourceCode cell-code">

``` r
colSums(is.na(cdc_data))
```

</div>

<div class="cell-output cell-output-stdout">

          YEAR   Location Death.Rate    Deaths.        URL
             0          0          0          0          0 

</div>

Code

<div id="cb11" class="sourceCode cell-code">

``` r
sum(duplicated(cdc_data[c("YEAR", "Location")]))
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 0

</div>

</div>

<div class="section level3">

### Census Region Classification

<div class="cell">

Code

<div id="cb13" class="sourceCode cell-code">

``` r
# Create a state-to-region mapping
region_map <- data.frame(
  Location = state.name,
  Region = as.character(state.region)
)

# Use the current Census region name
region_map$Region[
  region_map$Region == "North Central"
] <- "Midwest"

# Add the District of Columbia
region_map <- rbind(
  region_map,
  data.frame(
    Location = "District of Columbia",
    Region = "South"
  )
)

# Assign Census regions
cdc_data$Region <- factor(
  region_map$Region[
    match(cdc_data$Location, region_map$Location)
  ],
  levels = c("Northeast", "Midwest", "South", "West")
)

# Verify region assignment
sum(is.na(cdc_data$Region))
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 0

</div>

Code

<div id="cb15" class="sourceCode cell-code">

``` r
table(cdc_data$Region)
```

</div>

<div class="cell-output cell-output-stdout">

    Northeast   Midwest     South      West
          108       144       204       156 

</div>

Code

<div id="cb17" class="sourceCode cell-code">

``` r
table(cdc_data$YEAR, cdc_data$Region)
```

</div>

<div class="cell-output cell-output-stdout">

           Northeast Midwest South West
      2005         9      12    17   13
      2014         9      12    17   13
      2015         9      12    17   13
      2016         9      12    17   13
      2017         9      12    17   13
      2018         9      12    17   13
      2019         9      12    17   13
      2020         9      12    17   13
      2021         9      12    17   13
      2022         9      12    17   13
      2023         9      12    17   13
      2024         9      12    17   13

</div>

</div>

States were assigned to four Census regions using the `state.name` and
`state.region` objects in R. The original North Central category was
renamed Midwest, and the District of Columbia was assigned to the South
region.

</div>

</div>

<div class="section level2">

## Descriptive Analysis

<div class="section level3">

### Overall Distribution of Firearm Mortality

<div class="cell">

Code

<div id="cb19" class="sourceCode cell-code">

``` r
summary(cdc_data$Death.Rate)
```

</div>

<div class="cell-output cell-output-stdout">

       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
       2.10   10.40   13.50   13.85   17.32   33.90 

</div>

Code

<div id="cb21" class="sourceCode cell-code">

``` r
sd(cdc_data$Death.Rate)
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 5.719966

</div>

Code

<div id="cb23" class="sourceCode cell-code">

``` r
summary(cdc_data$Deaths.)
```

</div>

<div class="cell-output cell-output-stdout">

       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
       28.0   205.0   582.0   803.7  1097.5  4630.0 

</div>

Code

<div id="cb25" class="sourceCode cell-code">

``` r
sum(cdc_data$Deaths.)
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 491849

</div>

</div>

</div>

<div class="section level3">

### Firearm Mortality by Census Region

<div class="cell">

Code

<div id="cb27" class="sourceCode cell-code">

``` r
regional_summary <- do.call(
  rbind,
  lapply(split(cdc_data, cdc_data$Region), function(d) {
    data.frame(
      Region = as.character(d$Region[1]),
      States = length(unique(d$Location)),
      Records = nrow(d),
      Mean = mean(d$Death.Rate),
      SD = sd(d$Death.Rate),
      Median = median(d$Death.Rate),
      Min = min(d$Death.Rate),
      Max = max(d$Death.Rate)
    )
  })
)

knitr::kable(
  regional_summary,
  digits = 2,
  row.names = FALSE,
  caption = "Table 1. Descriptive statistics of firearm mortality rates by Census region."
)
```

</div>

<div class="cell-output-display">

| Region    | States | Records |  Mean |   SD | Median | Min |  Max |
|:----------|-------:|--------:|------:|-----:|-------:|----:|-----:|
| Northeast |      9 |     108 |  7.36 | 3.45 |   5.55 | 3.0 | 14.8 |
| Midwest   |     12 |     144 | 12.72 | 3.63 |  12.20 | 6.6 | 24.2 |
| South     |     17 |     204 | 17.11 | 4.73 |  16.60 | 8.8 | 33.9 |
| West      |     13 |     156 | 15.13 | 5.76 |  15.15 | 2.1 | 27.8 |

Table 1. Descriptive statistics of firearm mortality rates by Census
region.

</div>

</div>

The South had the highest mean firearm mortality rate (17.11), followed
by the West (15.13), Midwest (12.72), and Northeast (7.36). The West had
the largest standard deviation, indicating greater variation across
state-year observations within this region.

These regional means are unweighted averages of state-level mortality
rates and should not be interpreted as population-weighted regional
mortality estimates.

</div>

<div class="section level3">

### Firearm Mortality by Year

<div class="cell">

Code

<div id="cb28" class="sourceCode cell-code">

``` r
annual_summary <- do.call(
  rbind,
  lapply(split(cdc_data, cdc_data$YEAR), function(d) {
    data.frame(
      Year = d$YEAR[1],
      Mean = mean(d$Death.Rate),
      SD = sd(d$Death.Rate),
      Median = median(d$Death.Rate),
      Min = min(d$Death.Rate),
      Max = max(d$Death.Rate),
      TotalDeaths = sum(d$Deaths.)
    )
  })
)

knitr::kable(
  annual_summary,
  digits = 2,
  row.names = FALSE,
  caption = "Table 2. Annual summary of firearm mortality rates and deaths."
)
```

</div>

<div class="cell-output-display">

| Year |  Mean |   SD | Median | Min |  Max | TotalDeaths |
|-----:|------:|-----:|-------:|----:|-----:|------------:|
| 2005 | 11.06 | 4.30 |   10.8 | 2.1 | 23.8 |       30694 |
| 2014 | 11.45 | 4.11 |   11.5 | 2.6 | 19.2 |       33594 |
| 2015 | 12.46 | 4.71 |   12.0 | 3.0 | 23.4 |       36252 |
| 2016 | 13.07 | 4.88 |   12.9 | 3.4 | 23.3 |       38658 |
| 2017 | 13.54 | 5.32 |   13.1 | 2.5 | 24.5 |       39773 |
| 2018 | 13.45 | 5.18 |   13.1 | 3.3 | 22.9 |       39740 |
| 2019 | 13.52 | 5.45 |   12.8 | 3.4 | 24.4 |       39707 |
| 2020 | 15.27 | 6.18 |   14.4 | 3.4 | 28.6 |       45222 |
| 2021 | 16.52 | 6.85 |   16.3 | 3.4 | 33.9 |       48830 |
| 2022 | 15.78 | 6.23 |   15.6 | 3.1 | 29.6 |       48204 |
| 2023 | 15.51 | 6.45 |   14.8 | 3.7 | 30.6 |       46728 |
| 2024 | 14.61 | 5.90 |   14.2 | 3.7 | 28.0 |       44447 |

Table 2. Annual summary of firearm mortality rates and deaths.

</div>

</div>

The mean state-level firearm mortality rate increased from 11.45 in 2014
to 16.52 in 2021. It subsequently decreased to 14.61 in 2024 but
remained above the 2014 level.

Variation in mortality rates across geographic units also increased
between 2014 and 2021. Observations are unavailable for 2006–2013,
limiting interpretation of changes between 2005 and 2014.

</div>

</div>

<div class="section level2">

## Data Visualization

<div class="section level3">

### Annual Firearm Mortality Rates

<div class="cell">

Code

<div id="cb29" class="sourceCode cell-code">

``` r
library(ggplot2)

ggplot(annual_summary, aes(x = Year, y = Mean)) +
  geom_line(
    data = subset(annual_summary, Year >= 2014),
    color = "#4E79A7",
    linewidth = 1
  ) +
  geom_point(color = "#4E79A7", size = 2.5) +
  scale_x_continuous(
    breaks = c(2005, 2014, 2016, 2018, 2020, 2022, 2024)
  ) +
  labs(
    title = "Annual Mean State-Level Firearm Mortality Rate",
    x = "Year",
    y = "Mean Death Rate"
  ) +
  theme_minimal()
```

</div>

<div class="cell-output-display">

<div>

![](cdc_analysis_files/figure-html/unnamed-chunk-6-1.png)

</div>

</div>

</div>

The mean state-level firearm mortality rate increased particularly
between 2019 and 2021, followed by a decline through 2024. The 2005
observation is shown separately because data are unavailable for the
intervening years.

</div>

<div class="section level3">

### Distribution of Firearm Mortality by Region

<div class="cell">

Code

<div id="cb30" class="sourceCode cell-code">

``` r
ggplot(
  cdc_data,
  aes(x = Region, y = Death.Rate, fill = Region)
) +
  geom_boxplot(alpha = 0.75, width = 0.6) +
  scale_fill_manual(
    values = c("#4E79A7", "#59A14F",
               "#E15759", "#F28E2B")
  ) +
  labs(
    title = "Distribution of Firearm Mortality by Census Region",
    x = "Census Region",
    y = "Firearm Mortality Rate"
  ) +
  theme_minimal() +
  theme(legend.position = "none")
```

</div>

<div class="cell-output-display">

<div>

![](cdc_analysis_files/figure-html/unnamed-chunk-7-1.png)

</div>

</div>

</div>

The distribution of firearm mortality rates differs across Census
regions. The South has the highest median, while the Northeast has the
lowest. The distributions overlap, indicating that firearm mortality
rates also vary across states within the same region.

</div>

<div class="section level3">

### Regional Trends Over Time

<div class="cell">

Code

<div id="cb31" class="sourceCode cell-code">

``` r
regional_annual <- aggregate(
  Death.Rate ~ YEAR + Region,
  data = cdc_data,
  FUN = mean
)

ggplot(
  regional_annual,
  aes(x = YEAR, y = Death.Rate, color = Region)
) +
  geom_line(
    data = subset(regional_annual, YEAR >= 2014),
    linewidth = 0.9
  ) +
  geom_point(size = 2) +
  scale_color_manual(
    values = c("#4E79A7", "#59A14F",
               "#E15759", "#F28E2B")
  ) +
  scale_x_continuous(
    breaks = c(2005, 2014, 2016, 2018, 2020, 2022, 2024)
  ) +
  labs(
    title = "Firearm Mortality Trends by Census Region",
    x = "Year",
    y = "Mean State-Level Death Rate",
    color = "Census Region"
  ) +
  theme_minimal()
```

</div>

<div class="cell-output-display">

<div>

![](cdc_analysis_files/figure-html/unnamed-chunk-8-1.png)

</div>

</div>

</div>

The South had the highest mean state-level firearm mortality rate in
each observed year, while the Northeast had the lowest. Mean rates
increased across all four regions between 2019 and 2021, although the
magnitude of change differed by region.

</div>

<div class="section level3">

### Geographic Distribution in 2024

<div class="cell">

Code

<div id="cb32" class="sourceCode cell-code">

``` r
library(usmap)

map_data_2024 <- subset(
  cdc_data,
  YEAR == 2024,
  select = c(Location, Death.Rate)
)

names(map_data_2024)[1] <- "state"

nrow(map_data_2024)
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 51

</div>

</div>

<div class="cell">

Code

<div id="cb34" class="sourceCode cell-code">

``` r
usmap::plot_usmap(
  regions = "states",
  data = map_data_2024,
  values = "Death.Rate",
  color = "white"
) +
  scale_fill_gradient(
    low = "#FEE8C8",
    high = "#B30000",
    name = "Firearm Mortality Rate"
  ) +
  labs(
    title = "Firearm Mortality Rates by State, 2024",
    caption = "Source: CDC firearm mortality data"
  ) +
  theme(legend.position = "right")
```

</div>

<div class="cell-output-display">

<div>

![](cdc_analysis_files/figure-html/unnamed-chunk-10-1.png)

</div>

</div>

</div>

Firearm mortality rates in 2024 varied substantially across states.
Higher rates were observed in several Southern and Western states,
including Alaska, while lower rates were observed in parts of the
Northeast. These geographic patterns are generally consistent with the
regional differences observed across the study years.

</div>

<div class="section level3">

### States with Higher Average Mortality Rates

<div class="cell">

Code

<div id="cb35" class="sourceCode cell-code">

``` r
state_summary <- aggregate(
  Death.Rate ~ Location,
  data = cdc_data,
  FUN = mean
)

state_summary <- state_summary[
  order(-state_summary$Death.Rate),
]

knitr::kable(
  head(state_summary, 10),
  digits = 2,
  row.names = FALSE,
  caption = "Table 3. Ten geographic units with the highest mean firearm mortality rates across observed years."
)
```

</div>

<div class="cell-output-display">

| Location             | Death.Rate |
|:---------------------|-----------:|
| Mississippi          |      24.32 |
| Louisiana            |      23.27 |
| Alaska               |      22.69 |
| Alabama              |      22.14 |
| New Mexico           |      21.48 |
| Wyoming              |      20.54 |
| Montana              |      20.12 |
| Missouri             |      20.10 |
| Arkansas             |      19.65 |
| District of Columbia |      19.22 |

Table 3. Ten geographic units with the highest mean firearm mortality
rates across observed years.

</div>

</div>

Mississippi had the highest mean firearm mortality rate across the
observed years (24.32), followed by Louisiana (23.27) and Alaska
(22.69). Several geographic units with high mean rates were located in
the South and West. However, a high average mortality rate does not
necessarily indicate consistently high mortality in every observed year.

</div>

<div class="section level3">

### Persistence of High Firearm Mortality

<div class="cell">

Code

<div id="cb36" class="sourceCode cell-code">

``` r
# Calculate the 75th percentile for each observed year
annual_cutoffs <- aggregate(
  Death.Rate ~ YEAR,
  data = cdc_data,
  FUN = function(x) quantile(x, 0.75)
)

names(annual_cutoffs)[2] <- "AnnualCutoff"

# Assign the annual cutoff to each record
cdc_data$AnnualCutoff <- annual_cutoffs$AnnualCutoff[
  match(cdc_data$YEAR, annual_cutoffs$YEAR)
]

# Identify relatively high mortality within each year
cdc_data$HighAnnualRate <- as.integer(
  cdc_data$Death.Rate >= cdc_data$AnnualCutoff
)

# Summarize persistence by geographic unit
persistence_table <- do.call(
  rbind,
  lapply(split(cdc_data, cdc_data$Location), function(d) {
    data.frame(
      Location = d$Location[1],
      Region = as.character(d$Region[1]),
      MeanRate = mean(d$Death.Rate),
      HighMortalityYears = sum(d$HighAnnualRate),
      ObservedYears = nrow(d),
      Proportion = mean(d$HighAnnualRate)
    )
  })
)

persistence_table <- persistence_table[
  order(
    -persistence_table$HighMortalityYears,
    -persistence_table$MeanRate
  ),
]

knitr::kable(
  head(persistence_table, 10),
  digits = 3,
  row.names = FALSE,
  caption = "Table 4. Geographic units with persistent high firearm mortality across observed years."
)
```

</div>

<div class="cell-output-display">

| Location       | Region  | MeanRate | HighMortalityYears | ObservedYears | Proportion |
|:---------------|:--------|---------:|-------------------:|--------------:|-----------:|
| Mississippi    | South   |   24.325 |                 12 |            12 |      1.000 |
| Louisiana      | South   |   23.267 |                 12 |            12 |      1.000 |
| Alaska         | West    |   22.692 |                 12 |            12 |      1.000 |
| Alabama        | South   |   22.142 |                 12 |            12 |      1.000 |
| New Mexico     | West    |   21.483 |                 12 |            12 |      1.000 |
| Montana        | West    |   20.125 |                 12 |            12 |      1.000 |
| Arkansas       | South   |   19.650 |                 12 |            12 |      1.000 |
| South Carolina | South   |   18.608 |                 12 |            12 |      1.000 |
| Wyoming        | West    |   20.542 |                 11 |            12 |      0.917 |
| Missouri       | Midwest |   20.100 |                 11 |            12 |      0.917 |

Table 4. Geographic units with persistent high firearm mortality across
observed years.

</div>

</div>

Eight states had firearm mortality rates at or above the annual 75th
percentile in all 12 observed years. Wyoming and Missouri reached this
threshold in 11 of the 12 observed years.

Most states with consistently high mortality rates were located in the
South and West. South Carolina did not rank among the ten geographic
units with the highest mean mortality rates but consistently remained at
or above the annual threshold.

</div>

</div>

<div class="section level2">

## Predictive Modeling

<div class="section level3">

### State-Level Train-Test Split

<div class="cell">

Code

<div id="cb37" class="sourceCode cell-code">

``` r
set.seed(260)

state_data <- unique(
  cdc_data[, c("Location", "Region")]
)

cdc_train_states <- unlist(
  lapply(
    split(state_data$Location, state_data$Region),
    function(states) {
      sample(
        states,
        size = floor(0.8 * length(states))
      )
    }
  ),
  use.names = FALSE
)

cdc_train <- subset(
  cdc_data,
  Location %in% cdc_train_states
)

cdc_test <- subset(
  cdc_data,
  !Location %in% cdc_train_states
)

# Check sample sizes
nrow(cdc_train)
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 468

</div>

Code

<div id="cb39" class="sourceCode cell-code">

``` r
nrow(cdc_test)
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 144

</div>

Code

<div id="cb41" class="sourceCode cell-code">

``` r
length(unique(cdc_train$Location))
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 39

</div>

Code

<div id="cb43" class="sourceCode cell-code">

``` r
length(unique(cdc_test$Location))
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 12

</div>

Code

<div id="cb45" class="sourceCode cell-code">

``` r
# Check for data leakage
length(intersect(
  cdc_train$Location,
  cdc_test$Location
))
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 0

</div>

Code

<div id="cb47" class="sourceCode cell-code">

``` r
# Geographic units by region
table(unique(
  cdc_train[, c("Location", "Region")]
)$Region)
```

</div>

<div class="cell-output cell-output-stdout">

    Northeast   Midwest     South      West
            7         9        13        10 

</div>

Code

<div id="cb49" class="sourceCode cell-code">

``` r
table(unique(
  cdc_test[, c("Location", "Region")]
)$Region)
```

</div>

<div class="cell-output cell-output-stdout">

    Northeast   Midwest     South      West
            2         3         4         3 

</div>

</div>

</div>

<div class="section level3">

### Definition of High Firearm Mortality

<div class="cell">

Code

<div id="cb51" class="sourceCode cell-code">

``` r
mortality_cutoff <- as.numeric(
  quantile(cdc_train$Death.Rate, 0.75)
)

mortality_cutoff
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 16.7

</div>

Code

<div id="cb53" class="sourceCode cell-code">

``` r
cdc_train$HighMortality <- as.integer(
  cdc_train$Death.Rate >= mortality_cutoff
)

cdc_test$HighMortality <- as.integer(
  cdc_test$Death.Rate >= mortality_cutoff
)

# Training outcome distribution
table(cdc_train$HighMortality)
```

</div>

<div class="cell-output cell-output-stdout">

      0   1
    349 119 

</div>

Code

<div id="cb55" class="sourceCode cell-code">

``` r
prop.table(table(cdc_train$HighMortality))
```

</div>

<div class="cell-output cell-output-stdout">

            0         1
    0.7457265 0.2542735 

</div>

Code

<div id="cb57" class="sourceCode cell-code">

``` r
# Test outcome distribution
table(cdc_test$HighMortality)
```

</div>

<div class="cell-output cell-output-stdout">

     0  1
    81 63 

</div>

Code

<div id="cb59" class="sourceCode cell-code">

``` r
prop.table(table(cdc_test$HighMortality))
```

</div>

<div class="cell-output cell-output-stdout">

         0      1
    0.5625 0.4375 

</div>

</div>

The training set contains 468 records from 39 geographic units, while
the test set contains 144 records from 12 geographic units. No
geographic unit appears in both sets.

Relatively high firearm mortality was defined using the 75th percentile
of mortality rates in the training set, corresponding to a death rate of
16.7. The same threshold was applied to the test set.

The proportion of high-mortality records was higher in the test set
(43.75%) than in the training set (25.43%). This difference reflects
variation in mortality rates across the selected geographic units.

</div>

<div class="section level3">

### State-Level Cross-Validation

<div class="cell">

Code

<div id="cb61" class="sourceCode cell-code">

``` r
set.seed(260)

cdc_train_units <- unique(
  cdc_train[, c("Location", "Region")]
)

cdc_train_units$Fold <- NA_integer_

for (region in levels(cdc_train_units$Region)) {

  idx <- which(cdc_train_units$Region == region)

  cdc_train_units$Fold[idx] <- sample(
    rep(1:5, length.out = length(idx))
  )
}

cdc_train$Fold <- cdc_train_units$Fold[
  match(cdc_train$Location, cdc_train_units$Location)
]

# Geographic units by fold and region
table(
  cdc_train_units$Fold,
  cdc_train_units$Region
)
```

</div>

<div class="cell-output cell-output-stdout">

        Northeast Midwest South West
      1         2       2     3    2
      2         2       2     3    2
      3         1       2     3    2
      4         1       2     2    2
      5         1       1     2    2

</div>

Code

<div id="cb63" class="sourceCode cell-code">

``` r
# Record counts by fold
table(cdc_train$Fold)
```

</div>

<div class="cell-output cell-output-stdout">

      1   2   3   4   5
    108 108  96  84  72 

</div>

Code

<div id="cb65" class="sourceCode cell-code">

``` r
# Verify that each geographic unit belongs to one fold
all(tapply(
  cdc_train$Fold,
  cdc_train$Location,
  function(x) length(unique(x)) == 1
))
```

</div>

<div class="cell-output cell-output-stdout">

    [1] TRUE

</div>

</div>

</div>

<div class="section level3">

### Fold-Specific Outcome Thresholds

<div class="cell">

Code

<div id="cb67" class="sourceCode cell-code">

``` r
cdc_cv_check <- do.call(
  rbind,
  lapply(1:5, function(k) {

    cv_train <- subset(cdc_train, Fold != k)
    cv_valid <- subset(cdc_train, Fold == k)

    cutoff <- as.numeric(
      quantile(cv_train$Death.Rate, 0.75)
    )

    data.frame(
      Fold = k,
      Threshold = cutoff,
      TrainingRecords = nrow(cv_train),
      ValidationRecords = nrow(cv_valid),
      TrainingPositive = sum(cv_train$Death.Rate >= cutoff),
      ValidationPositive = sum(cv_valid$Death.Rate >= cutoff)
    )
  })
)

knitr::kable(
  cdc_cv_check,
  digits = 3,
  row.names = FALSE,
  caption = "Fold-specific mortality thresholds and outcome distributions."
)
```

</div>

<div class="cell-output-display">

| Fold | Threshold | TrainingRecords | ValidationRecords | TrainingPositive | ValidationPositive |
|-----:|----------:|----------------:|------------------:|-----------------:|-------------------:|
|    1 |    16.025 |             360 |               108 |               90 |                 45 |
|    2 |    16.800 |             360 |               108 |               93 |                 23 |
|    3 |    16.900 |             372 |                96 |               95 |                 15 |
|    4 |    16.700 |             384 |                84 |               97 |                 22 |
|    5 |    16.800 |             396 |                72 |              101 |                 15 |

Fold-specific mortality thresholds and outcome distributions.

</div>

</div>

Five-fold cross-validation was conducted at the geographic-unit level,
with all records from the same geographic unit assigned to the same
fold. The mortality threshold was calculated separately from the
training portion of each fold and applied to its corresponding
validation observations.

</div>

<div class="section level3">

### Logistic Regression

<div class="cell">

Code

<div id="cb68" class="sourceCode cell-code">

``` r
# Examine outcome distribution by region
table(cdc_train$Region, cdc_train$HighMortality)
```

</div>

<div class="cell-output cell-output-stdout">

                 0  1
      Northeast 84  0
      Midwest   98 10
      South     88 68
      West      79 41

</div>

Code

<div id="cb70" class="sourceCode cell-code">

``` r
# Fit bias-reduced Logistic Regression
cdc_logit <- glm(
  HighMortality ~ YEAR + Region,
  data = cdc_train,
  family = binomial,
  method = brglm2::brglmFit,
  type = "AS_mean"
)

summary(cdc_logit)
```

</div>

<div class="cell-output cell-output-stdout">

    Call:
    glm(formula = HighMortality ~ YEAR + Region, family = binomial,
        data = cdc_train, method = brglm2::brglmFit, type = "AS_mean")

    Deviance Residuals:
        Min       1Q   Median       3Q      Max
    -1.4862  -0.8034  -0.3269   0.8973   2.4314

    Coefficients:
                    Estimate Std. Error z value Pr(>|z|)
    (Intercept)   -341.71056   66.24983  -5.158 2.50e-07 ***
    YEAR             0.16668    0.03278   5.084 3.69e-07 ***
    RegionMidwest    2.92512    1.46538   1.996 0.045917 *
    RegionSouth      5.05069    1.43872   3.511 0.000447 ***
    RegionWest       4.61349    1.44223   3.199 0.001380 **
    ---
    Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1

    (Dispersion parameter for binomial family taken to be 1)

        Null deviance: 530.70  on 467  degrees of freedom
    Residual deviance: 400.54  on 463  degrees of freedom
    AIC:  410.54

    Type of estimator: AS_mean (mean bias-reducing adjusted score equations)
    Number of Fisher Scoring iterations: 4

</div>

</div>

No high-mortality observations were present in the Northeast region of
the training set, resulting in quasi-complete separation in the standard
Logistic Regression model. Bias-reduced Logistic Regression was
therefore used to obtain finite coefficient estimates while retaining
the original predictors.

</div>

<div class="section level3">

### Random Forest Hyperparameter Tuning

<div class="cell">

Code

<div id="cb72" class="sourceCode cell-code">

``` r
library(randomForest)
```

</div>

<div class="cell-output cell-output-stderr">

    randomForest 4.7-1.2

</div>

<div class="cell-output cell-output-stderr">

    Type rfNews() to see new features/changes/bug fixes.

</div>

<div class="cell-output cell-output-stderr">

    Attaching package: 'randomForest'

</div>

<div class="cell-output cell-output-stderr">

    The following object is masked from 'package:ggplot2':

        margin

</div>

Code

<div id="cb77" class="sourceCode cell-code">

``` r
library(pROC)
```

</div>

<div class="cell-output cell-output-stderr">

    Type 'citation("pROC")' for a citation.

</div>

<div class="cell-output cell-output-stderr">

    Attaching package: 'pROC'

</div>

<div class="cell-output cell-output-stderr">

    The following objects are masked from 'package:stats':

        cov, smooth, var

</div>

Code

<div id="cb81" class="sourceCode cell-code">

``` r
set.seed(260)

cdc_cv_results <- expand.grid(
  mtry = 1:2,
  Fold = 1:5
)

cdc_cv_results$AUC <- NA_real_

for (i in seq_len(nrow(cdc_cv_results))) {

  k <- cdc_cv_results$Fold[i]
  m <- cdc_cv_results$mtry[i]

  cv_train <- subset(cdc_train, Fold != k)
  cv_valid <- subset(cdc_train, Fold == k)

  # Calculate the outcome cutoff using fold training data
  cutoff <- as.numeric(
    quantile(cv_train$Death.Rate, 0.75)
  )

  cv_train$HighMortality <- as.integer(
    cv_train$Death.Rate >= cutoff
  )

  cv_valid$HighMortality <- as.integer(
    cv_valid$Death.Rate >= cutoff
  )

  # Fit Random Forest
  rf_cv <- randomForest(
    factor(HighMortality) ~ YEAR + Region,
    data = cv_train,
    ntree = 500,
    mtry = m
  )

  cv_prob <- predict(
    rf_cv,
    newdata = cv_valid,
    type = "prob"
  )[, "1"]

  cdc_cv_results$AUC[i] <- as.numeric(
    pROC::auc(
      pROC::roc(
        cv_valid$HighMortality,
        cv_prob,
        levels = c(0, 1),
        direction = "<",
        quiet = TRUE
      )
    )
  )
}

cdc_cv_results
```

</div>

<div class="cell-output cell-output-stdout">

       mtry Fold       AUC
    1     1    1 0.8841270
    2     2    1 0.8901235
    3     1    2 0.7214834
    4     2    2 0.7639386
    5     1    3 0.6995885
    6     2    3 0.7090535
    7     1    4 0.7829912
    8     2    4 0.7763930
    9     1    5 0.9292398
    10    2    5 0.9046784

</div>

</div>

<div class="cell">

Code

<div id="cb83" class="sourceCode cell-code">

``` r
cdc_cv_summary <- aggregate(
  AUC ~ mtry,
  data = cdc_cv_results,
  FUN = mean
)

cdc_cv_summary$SD <- aggregate(
  AUC ~ mtry,
  data = cdc_cv_results,
  FUN = sd
)$AUC

knitr::kable(
  cdc_cv_summary,
  digits = 4,
  row.names = FALSE,
  caption = "Random Forest performance across five state-level cross-validation folds."
)
```

</div>

<div class="cell-output-display">

| mtry |    AUC |     SD |
|-----:|-------:|-------:|
|    1 | 0.8035 | 0.1003 |
|    2 | 0.8088 | 0.0849 |

Random Forest performance across five state-level cross-validation
folds.

</div>

Code

<div id="cb84" class="sourceCode cell-code">

``` r
cdc_best_mtry <- cdc_cv_summary$mtry[
  which.max(cdc_cv_summary$AUC)
]

cdc_best_mtry
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 2

</div>

</div>

Random Forest achieved a slightly higher mean cross-validation ROC-AUC
with `mtry = 2` than with `mtry = 1` (0.8088 versus 0.8035). Therefore,
`mtry = 2` was selected for the final model.

</div>

<div class="section level3">

### Final Random Forest Model

<div class="cell">

Code

<div id="cb86" class="sourceCode cell-code">

``` r
set.seed(260)

cdc_rf <- randomForest(
  factor(HighMortality) ~ YEAR + Region,
  data = cdc_train,
  ntree = 500,
  mtry = cdc_best_mtry
)

cdc_rf
```

</div>

<div class="cell-output cell-output-stdout">

    Call:
     randomForest(formula = factor(HighMortality) ~ YEAR + Region,      data = cdc_train, ntree = 500, mtry = cdc_best_mtry)
                   Type of random forest: classification
                         Number of trees: 500
    No. of variables tried at each split: 2

            OOB estimate of  error rate: 27.99%
    Confusion matrix:
        0  1 class.error
    0 297 52   0.1489971
    1  79 40   0.6638655

</div>

</div>

</div>

<div class="section level3">

### Out-of-Fold Predictions

<div class="cell">

Code

<div id="cb88" class="sourceCode cell-code">

``` r
set.seed(260)

cdc_oof_logit <- rep(NA_real_, nrow(cdc_train))
cdc_oof_rf <- rep(NA_real_, nrow(cdc_train))
cdc_oof_actual <- rep(NA_integer_, nrow(cdc_train))

for (k in 1:5) {

  valid_idx <- which(cdc_train$Fold == k)

  cv_train <- cdc_train[-valid_idx, ]
  cv_valid <- cdc_train[valid_idx, ]

  # Define high mortality using fold training data
  cutoff <- as.numeric(
    quantile(cv_train$Death.Rate, 0.75)
  )

  cv_train$HighMortality <- as.integer(
    cv_train$Death.Rate >= cutoff
  )

  cv_valid$HighMortality <- as.integer(
    cv_valid$Death.Rate >= cutoff
  )

  # Bias-reduced Logistic Regression
  logit_cv <- glm(
    HighMortality ~ YEAR + Region,
    data = cv_train,
    family = binomial,
    method = brglm2::brglmFit,
    type = "AS_mean"
  )

  cdc_oof_logit[valid_idx] <- predict(
    logit_cv,
    newdata = cv_valid,
    type = "response"
  )

  # Random Forest
  rf_cv <- randomForest(
    factor(HighMortality) ~ YEAR + Region,
    data = cv_train,
    ntree = 500,
    mtry = cdc_best_mtry
  )

  cdc_oof_rf[valid_idx] <- predict(
    rf_cv,
    newdata = cv_valid,
    type = "prob"
  )[, "1"]

  # Store fold-specific outcome labels
  cdc_oof_actual[valid_idx] <- cv_valid$HighMortality
}

# Check completeness
sum(is.na(cdc_oof_logit))
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 0

</div>

Code

<div id="cb90" class="sourceCode cell-code">

``` r
sum(is.na(cdc_oof_rf))
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 0

</div>

Code

<div id="cb92" class="sourceCode cell-code">

``` r
sum(is.na(cdc_oof_actual))
```

</div>

<div class="cell-output cell-output-stdout">

    [1] 0

</div>

Code

<div id="cb94" class="sourceCode cell-code">

``` r
summary(cdc_oof_logit)
```

</div>

<div class="cell-output cell-output-stdout">

         Min.   1st Qu.    Median      Mean   3rd Qu.      Max.
    0.0004594 0.0471982 0.2402726 0.2579356 0.4369769 0.7411859 

</div>

Code

<div id="cb96" class="sourceCode cell-code">

``` r
summary(cdc_oof_rf)
```

</div>

<div class="cell-output cell-output-stdout">

       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
     0.0000  0.0000  0.0500  0.2151  0.4480  0.9900 

</div>

Code

<div id="cb98" class="sourceCode cell-code">

``` r
table(cdc_oof_actual)
```

</div>

<div class="cell-output cell-output-stdout">

    cdc_oof_actual
      0   1
    348 120 

</div>

</div>

</div>

<div class="section level3">

### Classification Threshold Selection

<div class="cell">

Code

<div id="cb100" class="sourceCode cell-code">

``` r
cdc_logit_threshold <- select_threshold(
  cdc_oof_actual,
  cdc_oof_logit
)

cdc_rf_threshold <- select_threshold(
  cdc_oof_actual,
  cdc_oof_rf
)
```

</div>

</div>

<div class="cell">

Code

<div id="cb101" class="sourceCode cell-code">

``` r
cdc_threshold_table <- rbind(
  cbind(
    Model = "Logistic Regression",
    cdc_logit_threshold
  ),
  cbind(
    Model = "Random Forest",
    cdc_rf_threshold
  )
)

knitr::kable(
  cdc_threshold_table,
  digits = 4,
  row.names = FALSE,
  caption = "Classification thresholds selected using state-level out-of-fold predictions."
)
```

</div>

<div class="cell-output-display">

| Model               | threshold | sensitivity | specificity |
|:--------------------|----------:|------------:|------------:|
| Logistic Regression |    0.2892 |      0.7917 |      0.6753 |
| Random Forest       |    0.0070 |      0.9583 |      0.5201 |

Classification thresholds selected using state-level out-of-fold
predictions.

</div>

</div>

Classification thresholds were selected by maximizing the Youden Index
using state-level out-of-fold predictions. The selected thresholds were
0.2892 for Logistic Regression and 0.0070 for Random Forest. Random
Forest achieved higher sensitivity but lower specificity at its selected
threshold. Both thresholds were held fixed for subsequent evaluation on
the test set.

</div>

</div>

<div class="section level2">

## Model Evaluation

<div class="section level3">

### Test Set Predictions

<div class="cell">

Code

<div id="cb102" class="sourceCode cell-code">

``` r
cdc_test$LogitProb <- predict(
  cdc_logit,
  newdata = cdc_test,
  type = "response"
)

cdc_test$RFProb <- predict(
  cdc_rf,
  newdata = cdc_test,
  type = "prob"
)[, "1"]

summary(cdc_test$LogitProb)
```

</div>

<div class="cell-output cell-output-stdout">

         Min.   1st Qu.    Median      Mean   3rd Qu.      Max.
    0.0005441 0.0577648 0.2252000 0.2564789 0.4298130 0.6685665 

</div>

Code

<div id="cb104" class="sourceCode cell-code">

``` r
summary(cdc_test$RFProb)
```

</div>

<div class="cell-output cell-output-stdout">

       Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
     0.0000  0.0000  0.0340  0.2073  0.3930  0.9140 

</div>

</div>

</div>

<div class="section level3">

### Classification Metrics

</div>

<div class="section level3">

### Overall Model Performance

<div class="cell">

Code

<div id="cb106" class="sourceCode cell-code">

``` r
cdc_logit_metrics <- evaluate_model(
  cdc_test$HighMortality,
  cdc_test$LogitProb,
  cdc_logit_threshold$threshold
)

cdc_rf_metrics <- evaluate_model(
  cdc_test$HighMortality,
  cdc_test$RFProb,
  cdc_rf_threshold$threshold
)

cdc_performance <- rbind(
  cbind(
    Model = "Logistic Regression",
    cdc_logit_metrics
  ),
  cbind(
    Model = "Random Forest",
    cdc_rf_metrics
  )
)

knitr::kable(
  cdc_performance,
  digits = 4,
  row.names = FALSE,
  caption = "Table 5. Predictive performance on the held-out geographic units."
)
```

</div>

<div class="cell-output-display">

| Model               |    AUC | Accuracy | Sensitivity | Specificity |    FNR |  Brier |
|:--------------------|-------:|---------:|------------:|------------:|-------:|-------:|
| Logistic Regression | 0.8184 |   0.7500 |      0.6984 |      0.7901 | 0.3016 | 0.2123 |
| Random Forest       | 0.7785 |   0.6944 |      0.8730 |      0.5556 | 0.1270 | 0.2670 |

Table 5. Predictive performance on the held-out geographic units.

</div>

</div>

Logistic Regression achieved a higher ROC-AUC than Random Forest (0.8184
versus 0.7785). It also achieved higher accuracy and specificity and a
lower Brier score.

Random Forest achieved higher sensitivity and a lower false negative
rate, missing 8 high-mortality records compared with 19 for Logistic
Regression. However, its lower specificity indicates that more
non-high-mortality records were classified as positive.

These results show that better overall discrimination does not
necessarily correspond to a lower false negative rate.

</div>

<div class="section level3">

### ROC Curves

<div class="cell">

Code

<div id="cb107" class="sourceCode cell-code">

``` r
cdc_roc_logit <- pROC::roc(
  cdc_test$HighMortality,
  cdc_test$LogitProb,
  levels = c(0, 1),
  direction = "<",
  quiet = TRUE
)

cdc_roc_rf <- pROC::roc(
  cdc_test$HighMortality,
  cdc_test$RFProb,
  levels = c(0, 1),
  direction = "<",
  quiet = TRUE
)

pROC::ggroc(
  list(
    "Logistic Regression" = cdc_roc_logit,
    "Random Forest" = cdc_roc_rf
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
    title = "ROC Curves on the Held-Out Geographic Units",
    x = "False Positive Rate",
    y = "True Positive Rate",
    color = "Model"
  ) +
  coord_equal() +
  theme_minimal()
```

</div>

<div class="cell-output-display">

<div>

![](cdc_analysis_files/figure-html/unnamed-chunk-26-1.png)

</div>

</div>

</div>

Both models achieved discrimination above the random classification
benchmark. Logistic Regression achieved a higher ROC-AUC than Random
Forest (0.8184 versus 0.7785), indicating better overall discrimination
on the held-out geographic units.

</div>

<div class="section level3">

### Model Calibration

<div class="cell">

Code

<div id="cb108" class="sourceCode cell-code">

``` r
cdc_calibration <- rbind(
  calibration_summary(
    cdc_test$HighMortality,
    cdc_test$LogitProb,
    "Logistic Regression",
    n_bins = 5
  ),
  calibration_summary(
    cdc_test$HighMortality,
    cdc_test$RFProb,
    "Random Forest",
    n_bins = 5
  )
)

ggplot(
  cdc_calibration,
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
    title = "Calibration of Predicted High-Mortality Probabilities",
    x = "Mean Predicted Probability",
    y = "Observed Outcome Proportion",
    color = "Model"
  ) +
  coord_equal(xlim = c(0, 1), ylim = c(0, 1)) +
  theme_minimal()
```

</div>

<div class="cell-output-display">

<div>

![](cdc_analysis_files/figure-html/unnamed-chunk-27-1.png)

</div>

</div>

</div>

Both models tended to underestimate the probability of relatively high
firearm mortality. This pattern may partly reflect the higher proportion
of high-mortality records in the test set than in the training set.
Logistic Regression achieved a lower Brier score, although neither model
showed consistently good calibration across the prediction range.

</div>

</div>

<div class="section level2">

## Regional Subgroup Performance

<div class="cell">

Code

<div id="cb109" class="sourceCode cell-code">

``` r
evaluate_regions <- function(
    data, prob_var, threshold, model_name) {

  groups <- split(data, data$Region)

  results <- lapply(names(groups), function(g) {

    d <- groups[[g]]

    metrics <- evaluate_model(
      d$HighMortality,
      d[[prob_var]],
      threshold
    )

    data.frame(
      Model = model_name,
      Region = g,
      Records = nrow(d),
      GeographicUnits = length(unique(d$Location)),
      Positive = sum(d$HighMortality == 1),
      Prevalence = mean(d$HighMortality),
      metrics
    )
  })

  do.call(rbind, results)
}
```

</div>

</div>

<div class="cell">

Code

<div id="cb110" class="sourceCode cell-code">

``` r
cdc_region_performance <- rbind(
  evaluate_regions(
    cdc_test,
    "LogitProb",
    cdc_logit_threshold$threshold,
    "Logistic Regression"
  ),
  evaluate_regions(
    cdc_test,
    "RFProb",
    cdc_rf_threshold$threshold,
    "Random Forest"
  )
)

knitr::kable(
  cdc_region_performance,
  digits = 4,
  row.names = FALSE,
  caption = "Table 6. Model performance by Census region."
)
```

</div>

<div class="cell-output-display">

| Model               | Region    | Records | GeographicUnits | Positive | Prevalence |    AUC | Accuracy | Sensitivity | Specificity |    FNR |  Brier |
|:--------------------|:----------|--------:|----------------:|---------:|-----------:|-------:|---------:|------------:|------------:|-------:|-------:|
| Logistic Regression | Northeast |      24 |               2 |        0 |     0.0000 |     NA |   1.0000 |          NA |      1.0000 |     NA | 0.0000 |
| Logistic Regression | Midwest   |      36 |               3 |       10 |     0.2778 | 0.6154 |   0.7222 |      0.0000 |      1.0000 | 1.0000 | 0.2285 |
| Logistic Regression | South     |      48 |               4 |       33 |     0.6875 | 0.6253 |   0.7292 |      0.9091 |      0.3333 | 0.0909 | 0.2675 |
| Logistic Regression | West      |      36 |               3 |       20 |     0.5556 | 0.6875 |   0.6389 |      0.7000 |      0.5625 | 0.3000 | 0.2639 |
| Random Forest       | Northeast |      24 |               2 |        0 |     0.0000 |     NA |   1.0000 |          NA |      1.0000 |     NA | 0.0000 |
| Random Forest       | Midwest   |      36 |               3 |       10 |     0.2778 | 0.5577 |   0.5833 |      0.5000 |      0.6154 | 0.5000 | 0.2641 |
| Random Forest       | South     |      48 |               4 |       33 |     0.6875 | 0.6212 |   0.7292 |      0.9091 |      0.3333 | 0.0909 | 0.3314 |
| Random Forest       | West      |      36 |               3 |       20 |     0.5556 | 0.6688 |   0.5556 |      1.0000 |      0.0000 | 0.0000 | 0.3622 |

Table 6. Model performance by Census region.

</div>

</div>

Both models showed differences in classification performance across
Census regions. In the Midwest, Logistic Regression missed all 10
high-mortality records, while Random Forest correctly identified five of
them.

In the West, Random Forest classified all records as positive, resulting
in a sensitivity of 1 and a specificity of 0. Both models achieved the
same sensitivity and specificity in the South.

No high-mortality records were present in the Northeast test sample.
Therefore, ROC-AUC, sensitivity, and false negative rates could not be
calculated for this region.

These regional results should be interpreted with caution because each
region contains only two to four held-out geographic units.

<div class="section level3">

### False Negative Rates by Census Region

<div class="cell">

Code

<div id="cb111" class="sourceCode cell-code">

``` r
cdc_region_performance$Region <- factor(
  cdc_region_performance$Region,
  levels = c("Northeast", "Midwest", "South", "West")
)

ggplot(
  cdc_region_performance,
  aes(x = Region, y = FNR, fill = Model)
) +
  geom_col(
    position = "dodge",
    width = 0.65,
    na.rm = TRUE
  ) +
  annotate(
    "text",
    x = 1,
    y = 0.08,
    label = "NA",
    color = "gray40"
  ) +
  scale_y_continuous(
    labels = scales::label_percent(),
    limits = c(0, 1)
  ) +
  scale_fill_manual(
    values = c("#4E79A7", "#E15759")
  ) +
  labs(
    title = "False Negative Rates by Census Region",
    x = "Census Region",
    y = "False Negative Rate",
    fill = "Model",
    caption = "NA: No positive observations in the Northeast test sample."
  ) +
  theme_minimal()
```

</div>

<div class="cell-output-display">

<div>

![](cdc_analysis_files/figure-html/unnamed-chunk-30-1.png)

</div>

</div>

</div>

</div>

<div class="section level3">

### Specificity by Census Region

<div class="cell">

Code

<div id="cb112" class="sourceCode cell-code">

``` r
ggplot(
  cdc_region_performance,
  aes(x = Region, y = Specificity, fill = Model)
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
    title = "Specificity by Census Region",
    x = "Census Region",
    y = "Specificity",
    fill = "Model"
  ) +
  theme_minimal()
```

</div>

<div class="cell-output-display">

<div>

![](cdc_analysis_files/figure-html/unnamed-chunk-31-1.png)

</div>

</div>

</div>

</div>

</div>

<div class="section level2">

## Uncertainty Analysis

<div class="section level3">

### State-Level Cluster Bootstrap

</div>

<div class="section level3">

### Overall Performance Differences

<div class="cell">

Code

<div id="cb113" class="sourceCode cell-code">

``` r
set.seed(260)

B <- 1000

cdc_boot_results <- replicate(B, {

  d <- bootstrap_clusters(cdc_test, "Location")

  logit <- evaluate_model(
    d$HighMortality,
    d$LogitProb,
    cdc_logit_threshold$threshold
  )

  rf <- evaluate_model(
    d$HighMortality,
    d$RFProb,
    cdc_rf_threshold$threshold
  )

  c(
    Logit_AUC = logit$AUC,
    RF_AUC = rf$AUC,
    AUC_Difference = logit$AUC - rf$AUC,
    FNR_Difference = logit$FNR - rf$FNR,
    Brier_Difference = logit$Brier - rf$Brier
  )
})

cdc_boot_results <- as.data.frame(
  t(cdc_boot_results)
)

# Check undefined bootstrap estimates
colSums(is.na(cdc_boot_results))
```

</div>

<div class="cell-output cell-output-stdout">

           Logit_AUC           RF_AUC   AUC_Difference   FNR_Difference
                   0                0                0                0
    Brier_Difference
                   0 

</div>

</div>

<div class="cell">

Code

<div id="cb115" class="sourceCode cell-code">

``` r
cdc_observed <- c(
  Logit_AUC = cdc_logit_metrics$AUC,
  RF_AUC = cdc_rf_metrics$AUC,
  AUC_Difference =
    cdc_logit_metrics$AUC - cdc_rf_metrics$AUC,
  FNR_Difference =
    cdc_logit_metrics$FNR - cdc_rf_metrics$FNR,
  Brier_Difference =
    cdc_logit_metrics$Brier - cdc_rf_metrics$Brier
)

cdc_bootstrap_ci <- data.frame(
  Metric = names(cdc_observed),
  Estimate = as.numeric(cdc_observed),
  Lower95CI = sapply(
    cdc_boot_results,
    quantile,
    probs = 0.025,
    na.rm = TRUE
  ),
  Upper95CI = sapply(
    cdc_boot_results,
    quantile,
    probs = 0.975,
    na.rm = TRUE
  )
)

knitr::kable(
  cdc_bootstrap_ci,
  digits = 4,
  row.names = FALSE,
  caption = "Table 7. State-level bootstrap confidence intervals for model performance."
)
```

</div>

<div class="cell-output-display">

| Metric            | Estimate | Lower95CI | Upper95CI |
|:------------------|---------:|----------:|----------:|
| Logit\_AUC        |   0.8184 |    0.6135 |    0.9895 |
| RF\_AUC           |   0.7785 |    0.5944 |    0.9324 |
| AUC\_Difference   |   0.0400 |    0.0050 |    0.0789 |
| FNR\_Difference   |   0.1746 |    0.0326 |    0.3462 |
| Brier\_Difference |  -0.0548 |   -0.0946 |   -0.0198 |

Table 7. State-level bootstrap confidence intervals for model
performance.

</div>

</div>

The state-level bootstrap results supported the observed differences in
model performance. Logistic Regression achieved a higher ROC-AUC, with a
difference of 0.0400 (95% CI: 0.0050–0.0789), and a lower Brier score.

Random Forest achieved a lower false negative rate, with a between-model
difference of 0.1746 (95% CI: 0.0326–0.3462).

These intervals reflect uncertainty across the held-out geographic units
with the fitted models and classification thresholds held fixed. The
relatively small number of geographic units limits the interpretation of
these results.

</div>

<div class="section level3">

### Regional False Negative Rate Differences

<div class="cell">

Code

<div id="cb116" class="sourceCode cell-code">

``` r
regional_fnr_gap <- function(data, prob_var, threshold) {

  midwest <- subset(
    data,
    Region == "Midwest" & HighMortality == 1
  )

  south <- subset(
    data,
    Region == "South" & HighMortality == 1
  )

  if (nrow(midwest) == 0 || nrow(south) == 0) {
    return(NA_real_)
  }

  mean(midwest[[prob_var]] < threshold) -
    mean(south[[prob_var]] < threshold)
}
```

</div>

</div>

<div class="cell">

Code

<div id="cb117" class="sourceCode cell-code">

``` r
bootstrap_regions <- function(data) {

  regional_data <- split(data, data$Region)

  sampled_data <- lapply(
    regional_data,
    function(d) {
      bootstrap_clusters(d, "Location")
    }
  )

  do.call(rbind, sampled_data)
}

set.seed(260)

cdc_boot_gaps <- replicate(1000, {

  d <- bootstrap_regions(cdc_test)

  lg <- regional_fnr_gap(
    d,
    "LogitProb",
    cdc_logit_threshold$threshold
  )

  rf <- regional_fnr_gap(
    d,
    "RFProb",
    cdc_rf_threshold$threshold
  )

  c(
    Logit_Gap = lg,
    RF_Gap = rf,
    Gap_Difference = lg - rf
  )
})

cdc_boot_gaps <- as.data.frame(t(cdc_boot_gaps))

colSums(is.na(cdc_boot_gaps))
```

</div>

<div class="cell-output cell-output-stdout">

         Logit_Gap         RF_Gap Gap_Difference
               306            306            306 

</div>

</div>

<div class="cell">

Code

<div id="cb119" class="sourceCode cell-code">

``` r
lg_gap <- regional_fnr_gap(
  cdc_test,
  "LogitProb",
  cdc_logit_threshold$threshold
)

rf_gap <- regional_fnr_gap(
  cdc_test,
  "RFProb",
  cdc_rf_threshold$threshold
)

cdc_gap_ci <- data.frame(
  Metric = names(cdc_boot_gaps),
  Estimate = c(
    lg_gap,
    rf_gap,
    lg_gap - rf_gap
  ),
  ValidReplicates = colSums(!is.na(cdc_boot_gaps)),
  Lower95CI = sapply(
    cdc_boot_gaps, quantile,
    probs = 0.025, na.rm = TRUE
  ),
  Upper95CI = sapply(
    cdc_boot_gaps, quantile,
    probs = 0.975, na.rm = TRUE
  ),
  row.names = NULL
)

knitr::kable(
  cdc_gap_ci,
  digits = 4,
  row.names = FALSE,
  caption = "Table 8. State-level bootstrap confidence intervals for regional false negative rate differences."
)
```

</div>

<div class="cell-output-display">

| Metric          | Estimate | ValidReplicates | Lower95CI | Upper95CI |
|:----------------|---------:|----------------:|----------:|----------:|
| Logit\_Gap      |   0.9091 |             694 |    0.8333 |       1.0 |
| RF\_Gap         |   0.4091 |             694 |    0.3333 |       0.5 |
| Gap\_Difference |   0.5000 |             694 |    0.5000 |       0.5 |

Table 8. State-level bootstrap confidence intervals for regional false
negative rate differences.

</div>

</div>

The difference in false negative rates between the Midwest and South was
0.9091 for Logistic Regression and 0.4091 for Random Forest.

Of the 1,000 bootstrap replicates, 694 produced valid estimates. The
remaining replicates did not contain positive observations in both
comparison regions.

The between-model difference remained constant across the valid
bootstrap replicates. Given the small number of geographic units and the
number of undefined estimates, these results should be interpreted as
exploratory rather than as precise estimates of regional differences.

</div>

</div>

<div class="section level2">

## Discussion

Firearm mortality rates varied across geographic regions and observed
years. The South had the highest mean state-level mortality rate, while
the Northeast had the lowest. Several states in the South and West
consistently had mortality rates at or above the annual 75th percentile.

Logistic Regression achieved better overall discrimination and a lower
Brier score than Random Forest. However, Random Forest achieved higher
sensitivity and a lower false negative rate at the selected
classification threshold.

Both models showed differences in classification performance across
Census regions. Logistic Regression missed all high-mortality records in
the Midwest, while Random Forest classified all records in the West as
positive. These findings illustrate the trade-off between sensitivity
and specificity across geographic groups.

</div>

<div class="section level2">

## Limitations

The dataset contains 51 geographic units across 12 observed years, with
no observations available for 2006–2013. The regional and annual means
are unweighted averages of state-level mortality rates rather than
population-weighted estimates.

The predictive models included only calendar year and Census region.
Other factors that may be associated with firearm mortality were not
included.

Relatively high firearm mortality was defined using a threshold derived
from the training data rather than an established public health
threshold. Changing this definition may affect the classification
results.

Model performance was evaluated using 12 held-out geographic units. The
small number of geographic units limits the precision of the overall and
regional performance estimates. The validation design evaluates
prediction for geographic units not included in model training rather
than prediction for future years.

Differences in regional classification errors do not establish whether
either model is fair in a broader social or ethical sense.

</div>

<div class="section level2">

## Conclusion

Firearm mortality rates showed substantial geographic and temporal
variation across the observed years. Logistic Regression achieved better
overall discrimination and probability prediction, while Random Forest
achieved a lower false negative rate.

These results highlight the importance of evaluating multiple
performance measures and examining regional differences in
classification errors rather than relying on overall predictive accuracy
alone.

</div>

<div class="section level2">

## AI Use Disclosure

ChatGPT also assisted with summarizing the existing results into an
abstract and configuring collapsible code in accordance with the
instructor’s updated project requirements.

I used ChatGPT (GPT-6.2) as a supplementary tool to assist with writing,
reviewing, and debugging R code, selecting statistical methods, and
interpreting analysis results. I also used it to review the presentation
of tables, figures, and written explanations.

Examples of prompts, translated or summarized in English, include:

-   “How can I assign states to Census regions in R?”
-   “How should I conduct state-level cross-validation?”
-   “How can I address quasi-complete separation in Logistic
    Regression?”
-   “How can I calculate state-level bootstrap confidence intervals?”
-   “Please help me interpret these results without overstating the
    findings.”

The R code was executed in RStudio, and the reported results were
checked against the corresponding outputs.

<div id="refs" class="references csl-bib-body hanging-indent"
role="list">

<div id="ref-Rees2022" class="csl-entry" role="listitem">

Rees, Chris A., Michael C. Monuteaux, Isabella Steidley, et al. 2022.
“Trends and Disparities in Firearm Fatalities in the United States,
1990-2021.” *JAMA Network Open* 5 (11): e2244221.
<https://doi.org/10.1001/jamanetworkopen.2022.44221>.

</div>

</div>

</div>

</div>
