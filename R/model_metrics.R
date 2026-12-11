#' Evaluate binary classification performance
#'
#' @param actual Observed binary outcomes coded as 0 or 1.
#' @param prob Predicted probabilities.
#' @param threshold Classification threshold.
#' @return A data frame containing model performance metrics.
#' @export
evaluate_model <- function(actual, prob, threshold) {
  
  predicted <- as.integer(prob >= threshold)
  
  TP <- sum(actual == 1 & predicted == 1)
  TN <- sum(actual == 0 & predicted == 0)
  FP <- sum(actual == 0 & predicted == 1)
  FN <- sum(actual == 1 & predicted == 0)
  
  sensitivity <- if (TP + FN > 0) {
    TP / (TP + FN)
  } else {
    NA_real_
  }
  
  specificity <- if (TN + FP > 0) {
    TN / (TN + FP)
  } else {
    NA_real_
  }
  
  auc_value <- if (length(unique(actual)) == 2) {
    as.numeric(
      pROC::auc(
        pROC::roc(
          actual, prob,
          levels = c(0, 1),
          direction = "<",
          quiet = TRUE
        )
      )
    )
  } else {
    NA_real_
  }
  
  data.frame(
    AUC = auc_value,
    Accuracy = mean(actual == predicted),
    Sensitivity = sensitivity,
    Specificity = specificity,
    FNR = 1 - sensitivity,
    Brier = mean((prob - actual)^2)
  )
}

#' Select a classification threshold using the Youden Index
#'
#' @param actual Observed binary outcomes.
#' @param prob Predicted probabilities.
#' @return A data frame containing the selected threshold,
#'   sensitivity, and specificity.
#' @export
select_threshold <- function(actual, prob) {
  
  roc_obj <- pROC::roc(
    actual,
    prob,
    levels = c(0, 1),
    direction = "<",
    quiet = TRUE
  )
  
  best <- pROC::coords(
    roc_obj,
    x = "best",
    best.method = "youden",
    ret = c("threshold", "sensitivity", "specificity"),
    transpose = FALSE
  )
  
  best[1, , drop = FALSE]
}

#' Summarize predicted probability calibration
#'
#' @param actual Observed binary outcomes.
#' @param prob Predicted probabilities.
#' @param model Model name.
#' @param n_bins Number of quantile-based groups.
#' @return A data frame for constructing calibration plots.
#' @export
calibration_summary <- function(
    actual, prob, model, n_bins = 10) {
  
  breaks <- unique(
    stats::quantile(
      prob,
      probs = seq(0, 1, length.out = n_bins + 1)
    )
  )
  
  groups <- if (length(breaks) < 2) {
    factor(rep("All", length(prob)))
  } else {
    cut(prob, breaks = breaks, include.lowest = TRUE)
  }
  
  d <- data.frame(
    Actual = actual,
    Predicted = prob,
    Group = groups
  )
  
  result <- stats::aggregate(
    cbind(Actual, Predicted) ~ Group,
    data = d,
    FUN = mean
  )
  
  result$Model <- model
  
  result
}

#' Generate a cluster bootstrap sample
#'
#' @param data A data frame.
#' @param cluster_var Name of the cluster identifier variable.
#' @return A bootstrap sample retaining all records
#'   within each sampled cluster.
#' @export
bootstrap_clusters <- function(data, cluster_var) {
  
  cluster_rows <- split(
    seq_len(nrow(data)),
    data[[cluster_var]]
  )
  
  sampled_clusters <- sample(
    names(cluster_rows),
    size = length(cluster_rows),
    replace = TRUE
  )
  
  sampled_rows <- unlist(
    cluster_rows[sampled_clusters],
    use.names = FALSE
  )
  
  data[sampled_rows, , drop = FALSE]
}

