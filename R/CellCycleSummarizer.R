# =============================================================================
# Cell Cycle Distribution Summary
#
# Function: CellCycleSummary
#
# Purpose:
#   Calculate the percentage of nuclei assigned to each cell cycle
#   category within individual experimental groups.
#
#   Expected cell cycle categories:
#   subG1, G1, S, G2 and postG2
#
#   G1 represents putative G0/G1 cells.
#   G2 represents putative G2/M cells.
#
# Dependencies:
#   Base R
#
# Output:
#   A data frame containing cell cycle percentages and the number
#   of total, classified and unclassified nuclei per group.
# =============================================================================

CellCycleSummary <- function(
    df,
    InputCol = "CellCycleName",
    GroupCol = "Group",
    IncludeUnclassified = FALSE
) {
  
  # ===========================================================================
  # 1. Validate input data
  # ===========================================================================
  
  # Check that the input is a data frame.
  if (!is.data.frame(df)) {
    stop("Input must be a data frame.")
  }
  
  # Check that the required columns are present.
  required_cols <- c(GroupCol, InputCol)
  
  missing_cols <- setdiff(required_cols, names(df))
  
  if (length(missing_cols) > 0) {
    stop(
      paste(
        "Missing required columns:",
        paste(missing_cols, collapse = ", ")
      )
    )
  }
  
  # Check that the input contains observations.
  if (nrow(df) == 0) {
    stop("Input data frame contains no rows.")
  }
  
  # Prevent observations with missing group identifiers from
  # being silently omitted during group splitting.
  if (anyNA(df[[GroupCol]])) {
    stop("Group column contains missing values.")
  }
  
  
  # ===========================================================================
  # 2. Define expected cell cycle categories
  # ===========================================================================
  
  stages <- c(
    "subG1",
    "G1",
    "S",
    "G2",
    "postG2"
  )
  
  
  # ===========================================================================
  # 3. Split data by experimental group
  # ===========================================================================
  
  # Each experimental group is summarized independently.
  
  df_split <- split(
    df,
    df[[GroupCol]],
    drop = TRUE
  )
  
  # Initialize a list to store the results.
  SummaryList <- list()
  
  
  # ===========================================================================
  # 4. Calculate cell cycle distributions
  # ===========================================================================
  
  for (group_name in names(df_split)) {
    
    # Extract measurements for the current group.
    i <- df_split[[group_name]]
    
    # Calculate the total number of nuclei.
    TotalNuclei <- nrow(i)
    
    # Extract cell cycle classifications.
    CellCycle <- as.character(i[[InputCol]])
    
    # Identify nuclei assigned to recognized cell cycle categories.
    ValidClassification <- !is.na(CellCycle) &
      CellCycle %in% stages
    
    # Count classified and unclassified nuclei.
    ClassifiedNuclei <- sum(ValidClassification)
    
    UnclassifiedNuclei <- TotalNuclei -
      ClassifiedNuclei
    
    
    # =======================================================================
    # 5. Check for unclassified nuclei
    # =======================================================================
    
    # Report missing or unexpected cell cycle classifications.
    # These observations are retained in the total nuclei count.
    
    if (UnclassifiedNuclei > 0) {
      
      warning(
        paste(
          group_name,
          "contains",
          UnclassifiedNuclei,
          "unclassified nuclei."
        ),
        call. = FALSE
      )
    }
    
    
    # =======================================================================
    # 6. Count nuclei in each cell cycle category
    # =======================================================================
    
    # Defining the factor levels ensures that all expected
    # categories are represented, including categories with
    # zero nuclei.
    
    StageCounts <- table(
      factor(
        CellCycle[ValidClassification],
        levels = stages
      )
    )
    
    
    # =======================================================================
    # 7. Calculate cell cycle percentages
    # =======================================================================
    
    # By default, percentages are calculated relative to
    # successfully classified nuclei.
    #
    # If IncludeUnclassified = TRUE, percentages are instead
    # calculated relative to all nuclei.
    
    if (IncludeUnclassified) {
      
      Denominator <- TotalNuclei
      
    } else {
      
      Denominator <- ClassifiedNuclei
      
    }
    
    # Avoid division by zero when no nuclei have been classified.
    
    if (Denominator > 0) {
      
      StagePercentages <- (
        StageCounts / Denominator
      ) * 100
      
    } else {
      
      StagePercentages <- setNames(
        rep(NA_real_, length(stages)),
        stages
      )
      
    }
    
    # Calculate the percentage of nuclei that were unclassified.
    PercentageUnclassified <- (
      UnclassifiedNuclei / TotalNuclei
    ) * 100
    
    
    # =======================================================================
    # 8. Generate group-level summary
    # =======================================================================
    
    # Retain the original percentage column names for
    # compatibility with downstream analysis scripts.
    
    SummaryList[[group_name]] <- data.frame(
      
      Group = group_name,
      
      SubG1 = as.numeric(
        StagePercentages["subG1"]
      ),
      
      G1 = as.numeric(
        StagePercentages["G1"]
      ),
      
      S = as.numeric(
        StagePercentages["S"]
      ),
      
      G2 = as.numeric(
        StagePercentages["G2"]
      ),
      
      postG2 = as.numeric(
        StagePercentages["postG2"]
      ),
      
      TotalNuclei = TotalNuclei,
      
      ClassifiedNuclei = ClassifiedNuclei,
      
      UnclassifiedNuclei = UnclassifiedNuclei,
      
      PercentageUnclassified = PercentageUnclassified,
      
      PercentageDenominator = Denominator,
      
      stringsAsFactors = FALSE
      
    )
    
  } # End experimental group loop
  
  
  # ===========================================================================
  # 9. Combine results across experimental groups
  # ===========================================================================
  
  summary_df <- do.call(
    rbind,
    SummaryList
  )
  
  rownames(summary_df) <- NULL
  
  
  # ===========================================================================
  # 10. Return cell cycle summary
  # ===========================================================================
  
  return(summary_df)
  
} # End function