# CellCycleSummary

## Overview

`CellCycleSummary()` calculates the percentage of nuclei assigned to each cell cycle category within an experimental group. It accepts previously classified single-nucleus measurements, including output from `CellCycleStagingManualV3()` or manually assigned cell cycle labels.

The function does not estimate DNA-content peaks, assign cell cycle stages or perform statistical hypothesis tests. It summarizes existing classifications and reports unclassified nuclei for quality control.

## Requirements

- R (record the version used for the manuscript analysis using `R.version.string`).
- Base R; no additional packages are required by the function.
- `CellCycleSummary.R` containing the function definition.

## Input data

The input is a data frame containing one row per nucleus and the following columns by default:

| Column | Description |
|---|---|
| `Group` | Experimental group identifier. |
| `CellCycleName` | Previously assigned cell cycle category. |

The recognized labels are case-sensitive: `subG1`, `G1`, `S`, `G2`, `postG2`. Missing or unexpected labels are counted as unclassified and generate a warning. Groups with missing identifiers are rejected rather than silently omitted.

When summarizing output from `CellCycleStagingManualV3()`, specify `InputCol = "CellCycleStage"`.

## Usage

```r
source("CellCycleSummary.R")

df <- read.csv("Classified_Nuclei.csv")
summary_df <- CellCycleSummary(df)
write.csv(summary_df, "CellCycle_Summary.csv", row.names = FALSE)
```

### Using the cell cycle staging function

```r
source("CellCycleStagingManualV3.R")
source("CellCycleSummary.R")

df <- read.csv("Nuclei.csv")
results <- CellCycleStagingManualV3(df)

summary_df <- CellCycleSummary(
  results$ProcessedData,
  InputCol = "CellCycleStage"
)
```

### Using alternative column names

```r
summary_df <- CellCycleSummary(
  df,
  InputCol = "CellCycleStage",
  GroupCol = "ExperimentalCondition"
)
```

## Function parameters

| Parameter | Default | Description |
|---|---|---|
| `df` | Required | Data frame containing individual nuclear classifications. |
| `InputCol` | `"CellCycleName"` | Column containing cell cycle labels. |
| `GroupCol` | `"Group"` | Column identifying experimental groups. |
| `IncludeUnclassified` | `FALSE` | If `FALSE`, use only successfully classified nuclei as the denominator. If `TRUE`, use all nuclei. |

## Analysis workflow

1. Validate the input data frame and required columns.
2. Split data by experimental group.
3. Identify recognized cell cycle labels and count classified and unclassified nuclei.
4. Count nuclei in each of the five categories, including zero-count categories.
5. Calculate stage percentages using the selected denominator.
6. Combine group-level results into a single data frame.

## Percentage calculation

For each stage, the percentage is calculated as:

`Stage percentage = (number of nuclei in stage / selected denominator) × 100`

By default, the denominator is the number of successfully classified nuclei, so the five stage percentages sum to approximately 100% when at least one nucleus is classified. If none are classified, the stage percentages are `NA`.

With `IncludeUnclassified = TRUE`, the denominator is the total number of nuclei, reproducing the denominator convention of the original function. Stage percentages may sum to less than 100% if some nuclei are unclassified. When all nuclei are classified, the two approaches are equivalent.

For example, if 40 of 100 nuclei are G1 and 20 nuclei are unclassified, the G1 percentage is 50% using classified nuclei and 40% using all nuclei.

```r
# Original denominator convention
summary_all <- CellCycleSummary(df, IncludeUnclassified = TRUE)
```

`PercentageUnclassified` always uses the total number of nuclei as its denominator, independently of this setting.

## Output columns

| Column | Description |
|---|---|
| `Group` | Experimental group identifier. |
| `SubG1` | Percentage assigned to subG1. |
| `G1` | Percentage assigned to putative G0/G1. |
| `S` | Percentage assigned to putative S phase. |
| `G2` | Percentage assigned to putative G2/M. |
| `postG2` | Percentage assigned to postG2. |
| `TotalNuclei` | Total number of input nuclei in the group. |
| `ClassifiedNuclei` | Number with recognized stage labels. |
| `UnclassifiedNuclei` | Number with missing or unexpected labels. |
| `PercentageUnclassified` | Percentage of all nuclei that are unclassified. |
| `PercentageDenominator` | Number of nuclei used to calculate stage percentages. |

## Quality control and statistical analysis

Review the number and proportion of unclassified nuclei for each group. Large or treatment-dependent differences in classification success should be investigated, as excluding unclassified nuclei can bias estimated distributions.

For inferential analyses, define groups so that each independent biological replicate is summarized separately. For example, if the relevant metadata columns exist:

```r
df$Group <- interaction(df$Experiment, df$Treatment,
                        df$Radiation, drop = TRUE)
```

Do not pool independent experiments into a single group when replicate-level percentages are required for statistical comparisons. The function does not perform statistical testing or validate the biological accuracy of upstream cell cycle assignments.

## Reproducibility

This documentation describes the revised function, which retains the original stage percentage column names but adds nucleus counts and changes the default denominator to successfully classified nuclei. Use `IncludeUnclassified = TRUE` to retain the original denominator convention. Record the code version, R version and denominator choice used for the final manuscript analysis. The revised function has not been validated against the original experimental dataset in preparing this documentation.

## Citation and contact

If using this function, please cite the associated manuscript [insert citation and DOI when available]. For questions, contact [corresponding author email].
