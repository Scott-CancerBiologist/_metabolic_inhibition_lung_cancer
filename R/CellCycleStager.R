# =============================================================================
# Cell Cycle Staging from Nuclear Fluorescence Intensity
#
# Version 3
#
# Estimates cell cycle distributions using integrated nuclear
# fluorescence intensity as a proxy for DNA content.
#
# Classification categories:
# subG1, G1, S, G2 and postG2
#
# G1 represents putative G0/G1 cells.
# G2 represents putative G2/M cells.
#
# Dependencies: Base R  
#  - tidyverse
#  - mclust
#  - boot
#  - pracma
#  - forcats
# =============================================================================

CellCycleStagingManualV3 <- function(
    df,
    InputCol_Integrated = "Intensity_IntegratedIntensity_Nuclei",
    InputCol_Mean = "Intensity_MeanIntensity_Nuclei",
    S_ThresholdCells = 200,
    G1BinMinModifier = 2,
    G1BinMaxModifier = 2,
    G2BinMinModifier = 2,
    G2BinMaxModifier = 3,
    MinThreshold = 1,
    MaxThreshold = 4,
    ThresholdStep = 0.2,
    MaxIterations = 100,
    HistogramBreaks = 100,
    Background = 0,
    MinG2Ratio = 1.6,
    ExpectedG2Ratio = 1.9
) {
  
  # ===========================================================================
  # 1. Validate input data and parameters
  # ===========================================================================
  
  required_cols <- c(
    "Group",
    InputCol_Integrated,
    InputCol_Mean
  )
  
  missing_cols <- setdiff(required_cols, names(df))
  
  if (length(missing_cols) > 0) {
    stop(
      paste(
        "Missing required columns:",
        paste(missing_cols, collapse = ", ")
      )
    )
  }
  
  if (nrow(df) == 0) {
    stop("Input data frame contains no rows.")
  }
  
  if (anyNA(df$Group)) {
    stop("Group column contains missing values.")
  }
  
  if (!is.numeric(df[[InputCol_Integrated]]) ||
      !is.numeric(df[[InputCol_Mean]])) {
    stop("Intensity columns must be numeric.")
  }
  
  modifiers <- c(
    G1BinMinModifier,
    G1BinMaxModifier,
    G2BinMinModifier,
    G2BinMaxModifier
  )
  
  if (any(!is.finite(modifiers)) || any(modifiers < 0)) {
    stop("Boundary modifiers must be finite and non-negative.")
  }
  
  if (G1BinMaxModifier + G2BinMinModifier >= 20) {
    stop("G1 and G2 classification boundaries would overlap.")
  }
  
  if (MinThreshold >= MaxThreshold ||
      ThresholdStep <= 0 ||
      MaxIterations < 1 ||
      S_ThresholdCells < 1 ||
      HistogramBreaks < 2 ||
      !is.finite(Background) ||
      MinG2Ratio <= 1 ||
      ExpectedG2Ratio < MinG2Ratio) {
    stop("Invalid classification parameters.")
  }
  
  
  # ===========================================================================
  # 2. Define helper functions
  # ===========================================================================
  
  # Calculate Pearson's second coefficient of skewness.
  # Return NA if there are insufficient observations or no variance.
  
  calculate_skew <- function(x) {
    
    x <- x[is.finite(x)]
    
    if (length(x) < 3) {
      return(NA_real_)
    }
    
    x_sd <- sd(x)
    
    if (!is.finite(x_sd) || x_sd <= 0) {
      return(NA_real_)
    }
    
    3 * (mean(x) - median(x)) / x_sd
  }
  
  
  # Standardize and shift values so that the minimum equals 1.
  # Invalid observations remain NA.
  
  safe_scale <- function(x) {
    
    result <- rep(NA_real_, length(x))
    
    valid <- is.finite(x)
    
    if (sum(valid) < 2) {
      return(result)
    }
    
    x_sd <- sd(x[valid])
    
    if (!is.finite(x_sd) || x_sd <= 0) {
      return(result)
    }
    
    z <- as.numeric(scale(x[valid]))
    
    result[valid] <- z - min(z) + 1
    
    return(result)
  }
  
  
  # Identify the midpoint of the most populated histogram bin.
  
  find_peak <- function(x, breaks = 100) {
    
    x <- x[is.finite(x)]
    
    if (length(x) < 3 || length(unique(x)) < 2) {
      return(NA_real_)
    }
    
    h <- hist(
      x,
      breaks = breaks,
      plot = FALSE
    )
    
    h$mids[which.max(h$counts)]
  }
  
  
  # Calculate the distance from the target skewness range.
  # A value of zero indicates skewness between 0.3 and 0.6.
  
  skew_distance <- function(skewness) {
    
    if (!is.finite(skewness)) {
      return(Inf)
    }
    
    max(
      0.3 - skewness,
      skewness - 0.6,
      0
    )
  }
  
  
  # ===========================================================================
  # 3. Initialize outputs
  # ===========================================================================
  
  processed <- list()
  PercentCellCycleList <- list()
  FlagsList <- list()
  DiagnosticsList <- list()
  
  # Process each experimental group independently.
  
  df_split <- split(df, df$Group, drop = TRUE)
  
  
  # ===========================================================================
  # 4. Process each experimental group
  # ===========================================================================
  
  for (group_name in names(df_split)) {
    
    message("Processing: ", group_name)
    
    i <- df_split[[group_name]]
    
    TotalNuclei <- nrow(i)
    
    QCNotes <- character()
    
    i$CellCycleStage <- NA_character_
    
    # Initialize diagnostic values.
    
    PeakG1 <- NA_real_
    PeakG2 <- NA_real_
    PeakG1Raw <- NA_real_
    PeakG2Raw <- NA_real_
    ObservedG2Ratio <- NA_real_
    FinalG2Ratio <- NA_real_
    
    G1Min <- NA_real_
    G1Max <- NA_real_
    G2Min <- NA_real_
    G2Max <- NA_real_
    
    MeanBound <- NA_real_
    InitialBound <- NA_real_
    FinalSkew <- NA_real_
    
    G2Corrected <- FALSE
    ThresholdConverged <- FALSE
    ClassificationSuccessful <- FALSE
    
    # =======================================================================
    # 5. Validate and standardize fluorescence measurements
    # =======================================================================
    
    # Background should represent the integrated fluorescence
    # background, in the same units as the input intensity.
    
    RawIntensity <- i[[InputCol_Integrated]] - Background
    
    valid <- is.finite(RawIntensity) & RawIntensity > 0
    
    ValidNuclei <- sum(valid)
    
    InvalidNuclei <- TotalNuclei - ValidNuclei
    
    if (InvalidNuclei > 0) {
      
      QCNotes <- c(
        QCNotes,
        paste(InvalidNuclei, "invalid DNA intensity measurements")
      )
    }
    
    # Flag low cell counts without automatically excluding the group.
    
    LowCellCount <- ValidNuclei < S_ThresholdCells
    
    if (LowCellCount) {
      
      QCNotes <- c(
        QCNotes,
        paste("Fewer than", S_ThresholdCells, "valid nuclei")
      )
    }
    
    # Mean intensity is retained for downstream visualization.
    # It is not used directly for cell cycle classification.
    
    i$MeanScaled <- safe_scale(i[[InputCol_Mean]])
    
    RawIntensity[!valid] <- NA_real_
    
    i$IntegratedScaled <- safe_scale(RawIntensity)
    
    
    # =======================================================================
    # 6. Check whether classification is possible
    # =======================================================================
    
    x <- i$IntegratedScaled[
      is.finite(i$IntegratedScaled)
    ]
    
    if (length(x) >= 6 &&
        length(unique(x)) >= 2) {
      
      # =====================================================================
      # 7. Estimate the boundary between G1 and G2 populations
      # =====================================================================
      
      InitialBound <- mean(x)
      
      # Restrict the initial boundary to permitted threshold limits.
      
      MeanBound <- min(
        max(InitialBound, MinThreshold),
        MaxThreshold
      )
      
      CurrentSkew <- calculate_skew(
        x[x < MeanBound]
      )
      
      BestBound <- MeanBound
      BestSkew <- CurrentSkew
      BestDistance <- skew_distance(CurrentSkew)
      
      # Evaluate threshold candidates within the permitted range.
      # Retain the candidate closest to the target skewness range.
      
      CandidateBounds <- unique(c(
        MeanBound,
        seq(
          MinThreshold,
          MaxThreshold,
          by = ThresholdStep
        ),
        MaxThreshold
      ))
      
      # Search thresholds closest to the initial estimate first.
      
      CandidateBounds <- CandidateBounds[
        order(abs(CandidateBounds - MeanBound))
      ]
      
      CandidateBounds <- head(
        CandidateBounds,
        MaxIterations
      )
      
      for (candidate in CandidateBounds) {
        
        PreliminaryG1 <- x[x < candidate]
        
        CandidateSkew <- calculate_skew(
          PreliminaryG1
        )
        
        CandidateDistance <- skew_distance(
          CandidateSkew
        )
        
        if (CandidateDistance < BestDistance) {
          
          BestBound <- candidate
          BestSkew <- CandidateSkew
          BestDistance <- CandidateDistance
        }
        
        if (CandidateDistance == 0) {
          break
        }
      }
      
      MeanBound <- BestBound
      FinalSkew <- BestSkew
      
      ThresholdConverged <- is.finite(FinalSkew) &&
        FinalSkew >= 0.3 &&
        FinalSkew <= 0.6
      
      if (!ThresholdConverged) {
        
        QCNotes <- c(
          QCNotes,
          "Target G1 skewness range not achieved"
        )
      }
      
      
      # =====================================================================
      # 8. Identify putative G1 and G2 intensity peaks
      # =====================================================================
      
      PeakG1 <- find_peak(
        x[x < MeanBound],
        breaks = HistogramBreaks
      )
      
      PeakG2 <- find_peak(
        x[x > MeanBound],
        breaks = HistogramBreaks
      )
      
      
      # =====================================================================
      # 9. Evaluate G2:G1 ratio using original fluorescence intensities
      # =====================================================================
      
      # The shifted Z-score transformation can be expressed as:
      #
      # ScaledIntensity =
      # (RawIntensity - MinimumRawIntensity) / RawSD + 1
      #
      # Therefore, the original intensity can be recovered using:
      #
      # RawIntensity =
      # (ScaledIntensity - 1) * RawSD + MinimumRawIntensity
      
      RawSD <- sd(RawIntensity[valid])
      
      MinimumRawIntensity <- min(
        RawIntensity[valid]
      )
      
      if (is.finite(PeakG1) &&
          is.finite(RawSD) &&
          RawSD > 0) {
        
        PeakG1Raw <- (
          (PeakG1 - 1) * RawSD
        ) + MinimumRawIntensity
        
        if (is.finite(PeakG2)) {
          
          PeakG2Raw <- (
            (PeakG2 - 1) * RawSD
          ) + MinimumRawIntensity
          
          ObservedG2Ratio <- PeakG2Raw / PeakG1Raw
        }
        
        # Apply the empirical G2 peak correction in the original
        # background-corrected fluorescence intensity space.
        
        if (!is.finite(ObservedG2Ratio) ||
            ObservedG2Ratio < MinG2Ratio) {
          
          PeakG2Raw <- PeakG1Raw * ExpectedG2Ratio
          
          # Convert the corrected G2 peak back to scaled units.
          
          PeakG2 <- (
            (PeakG2Raw - MinimumRawIntensity) / RawSD
          ) + 1
          
          G2Corrected <- TRUE
          
          QCNotes <- c(
            QCNotes,
            "G2 peak estimated using expected G2:G1 ratio"
          )
        }
        
        FinalG2Ratio <- PeakG2Raw / PeakG1Raw
        
        # Flag unusually high G2:G1 ratios for manual review.
        
        if (FinalG2Ratio > 2.4) {
          
          QCNotes <- c(
            QCNotes,
            "Unusually high G2:G1 intensity ratio"
          )
        }
        
        # Flag an estimated G2 peak outside the measured range.
        
        if (PeakG2 > max(x)) {
          
          QCNotes <- c(
            QCNotes,
            "Estimated G2 peak exceeds observed intensity range"
          )
        }
      }
      
      
      # =====================================================================
      # 10. Define classification boundaries
      # =====================================================================
      
      if (is.finite(PeakG1) &&
          is.finite(PeakG2) &&
          PeakG2 > PeakG1) {
        
        PeakRange <- PeakG2 - PeakG1
        
        # Retain the original approach of dividing the distance
        # between G1 and G2 peaks into 20 equal intervals.
        
        InterG1G2Bins <- PeakRange / 20
        
        G1Min <- PeakG1 -
          G1BinMinModifier * InterG1G2Bins
        
        G1Max <- PeakG1 +
          G1BinMaxModifier * InterG1G2Bins
        
        G2Min <- PeakG2 -
          G2BinMinModifier * InterG1G2Bins
        
        G2Max <- PeakG2 +
          G2BinMaxModifier * InterG1G2Bins
        
        
        # ===================================================================
        # 11. Assign putative cell cycle stages
        # ===================================================================
        
        y <- i$IntegratedScaled
        
        i$CellCycleStage[
          which(valid & y < G1Min)
        ] <- "subG1"
        
        i$CellCycleStage[
          which(valid & y >= G1Min & y <= G1Max)
        ] <- "G1"
        
        i$CellCycleStage[
          which(valid & y > G1Max & y < G2Min)
        ] <- "S"
        
        i$CellCycleStage[
          which(valid & y >= G2Min & y <= G2Max)
        ] <- "G2"
        
        i$CellCycleStage[
          which(valid & y > G2Max)
        ] <- "postG2"
        
        ClassificationSuccessful <- TRUE
        
      } else {
        
        QCNotes <- c(
          QCNotes,
          "Unable to establish valid G1 and G2 peaks"
        )
      }
      
    } else {
      
      QCNotes <- c(
        QCNotes,
        "Insufficient valid intensity variation for classification"
      )
    }
    
    
    # =======================================================================
    # 12. Calculate cell cycle percentages
    # =======================================================================
    
    stages <- c(
      "subG1", "G1", "S", "G2", "postG2"
    )
    
    StageCounts <- table(
      factor(
        i$CellCycleStage,
        levels = stages
      )
    )
    
    ClassifiedNuclei <- sum(StageCounts)
    
    # Percentages are calculated relative to successfully
    # classified nuclei, rather than including invalid measurements.
    
    if (ClassifiedNuclei > 0) {
      
      StagePercentages <- (
        StageCounts / ClassifiedNuclei
      ) * 100
      
    } else {
      
      StagePercentages <- setNames(
        rep(NA_real_, length(stages)),
        stages
      )
    }
    
    PercentCellCycle <- data.frame(
      Group = group_name,
      PercentageSubG1 = as.numeric(StagePercentages["subG1"]),
      PercentageG1 = as.numeric(StagePercentages["G1"]),
      PercentageS = as.numeric(StagePercentages["S"]),
      PercentageG2 = as.numeric(StagePercentages["G2"]),
      PercentagePostG2 = as.numeric(StagePercentages["postG2"]),
      TotalNuclei = TotalNuclei,
      ValidNuclei = ValidNuclei,
      ClassifiedNuclei = ClassifiedNuclei
    )
    
    
    # =======================================================================
    # 13. Generate quality control flags
    # =======================================================================
    
    # These flags are intended to identify groups requiring manual
    # inspection. They do not represent automatic exclusion criteria.
    #
    # Treatment-induced cell cycle arrest may produce genuine
    # distributions outside these empirical ranges.
    
    Flags <- data.frame(
      Group = group_name,
      
      subG1 = ifelse(
        StagePercentages["subG1"] > 5,
        "Yes", "No"
      ),
      
      G1 = ifelse(
        StagePercentages["G1"] < 20 |
          StagePercentages["G1"] > 60,
        "Yes", "No"
      ),
      
      S = ifelse(
        StagePercentages["S"] < 15 |
          StagePercentages["S"] > 40,
        "Yes", "No"
      ),
      
      G2 = ifelse(
        StagePercentages["G2"] < 10 |
          StagePercentages["G2"] > 40,
        "Yes", "No"
      ),
      
      postG2 = ifelse(
        StagePercentages["postG2"] > 5,
        "Yes", "No"
      ),
      
      LowCellCount = ifelse(
        LowCellCount, "Yes", "No"
      ),
      
      G2PeakCorrected = ifelse(
        G2Corrected, "Yes", "No"
      ),
      
      ThresholdConverged = ifelse(
        ThresholdConverged, "Yes", "No"
      ),
      
      ClassificationSuccessful = ifelse(
        ClassificationSuccessful, "Yes", "No"
      ),
      
      QCNotes = paste(
        QCNotes,
        collapse = "; "
      ),
      
      row.names = NULL
    )
    
    
    # =======================================================================
    # 14. Store classification diagnostics
    # =======================================================================
    
    # These values allow the user to reconstruct and visually
    # inspect the classification boundaries for each group.
    
    Diagnostics <- data.frame(
      Group = group_name,
      
      TotalNuclei = TotalNuclei,
      ValidNuclei = ValidNuclei,
      InvalidNuclei = InvalidNuclei,
      ClassifiedNuclei = ClassifiedNuclei,
      
      InitialBound = InitialBound,
      FinalBound = MeanBound,
      FinalSkew = FinalSkew,
      
      PeakG1 = PeakG1,
      PeakG2 = PeakG2,
      
      PeakG1Raw = PeakG1Raw,
      PeakG2Raw = PeakG2Raw,
      
      ObservedG2Ratio = ObservedG2Ratio,
      FinalG2Ratio = FinalG2Ratio,
      G2Corrected = G2Corrected,
      
      G1Min = G1Min,
      G1Max = G1Max,
      G2Min = G2Min,
      G2Max = G2Max
    )
    
    
    # =======================================================================
    # 15. Store results for the current group
    # =======================================================================
    
    processed[[group_name]] <- i
    
    PercentCellCycleList[[group_name]] <-
      PercentCellCycle
    
    FlagsList[[group_name]] <- Flags
    
    DiagnosticsList[[group_name]] <- Diagnostics
    
  }
  
  
  # ===========================================================================
  # 16. Combine results across experimental groups
  # ===========================================================================
  
  processed <- do.call(rbind, processed)
  
  processed$CellCycleStage <- factor(
    processed$CellCycleStage,
    levels = c(
      "subG1",
      "G1",
      "S",
      "G2",
      "postG2"
    )
  )
  
  PercentCellCycleList <- do.call(
    rbind, PercentCellCycleList
  )
  
  FlagsList <- do.call(
    rbind, FlagsList
  )
  
  DiagnosticsList <- do.call(
    rbind, DiagnosticsList
  )
  
  rownames(processed) <- NULL
  rownames(PercentCellCycleList) <- NULL
  rownames(FlagsList) <- NULL
  rownames(DiagnosticsList) <- NULL
  
  
  # ===========================================================================
  # 17. Return results
  # ===========================================================================
  
  return(list(
    ProcessedData = processed,
    PercentSummary = PercentCellCycleList,
    FlagWarnings = FlagsList,
    Diagnostics = DiagnosticsList
  ))
  
}