# CellCycleStagingManualV3

## Overview

`CellCycleStagingManualV3()` estimates cell cycle distributions from single-nucleus fluorescence measurements exported from CellProfiler. Integrated nuclear fluorescence intensity is used as a proxy for DNA content. Each experimental group is processed independently, and nuclei are assigned to five putative DNA-content categories: subG1, G1, S, G2 and postG2.

G1 includes putative G0/G1 nuclei, and G2 includes putative G2/M nuclei. These assignments are estimates based on DNA content rather than direct measurements of cell cycle progression.

## Requirements

- R (4.3.2).

Dependencies:
  - tidyverse
  - mclust
  - boot
  - pracma
  - forcats

`CellCycleStagingManualV3.R` containing the function definition.

## Input data

The input is a data frame with one row per nucleus. The default required columns are:

| Column | Description |
|---|---|
| `Group` | Experimental group identifier; should distinguish biological replicates when replicate-level summaries are required. |
| `Intensity_IntegratedIntensity_Nuclei` | Integrated fluorescence intensity of the nuclear DNA stain. |
| `Intensity_MeanIntensity_Nuclei` | Mean nuclear fluorescence intensity; scaled for downstream use but not used directly for staging. |

Use consistently acquired, unsaturated DNA-stain images and appropriately segmented nuclei. Group identifiers must not be missing. Intensity columns must be numeric. Non-finite or non-positive background-corrected integrated intensities are not classified.


## Analysis workflow

1. Split nuclear measurements by experimental group and identify invalid integrated intensity values.
2. Standardize intensity measurements within each group and shift the minimum scaled value to 1.
3. Estimate an intensity boundary separating preliminary lower- and higher-intensity populations. Search bounded candidate thresholds for a Pearson second skewness coefficient between 0.3 and 0.6 in the lower-intensity population. If the target is not reached, retain the best candidate and flag the group.
4. Identify putative G1 and G2 peaks using the most populated histogram bins below and above the estimated boundary, respectively.
5. Evaluate the G2:G1 peak ratio in original, background-corrected intensity units. If the G2 estimate is missing or its ratio is below the minimum, estimate G2 from the G1 peak using the expected ratio and flag the correction.
6. Divide the distance between the estimated peaks into 20 equal intervals and use the boundary modifiers to define the stage gates.
7. Assign nuclei to DNA-content categories and calculate percentages among successfully classified nuclei.
8. Generate quality control flags and diagnostic values for manual inspection.

## Function parameters

| Parameter | Default | Description |
|---|---|---|
| `df` | Required | Input data frame. |
| `InputCol_Integrated` | `Intensity_IntegratedIntensity_Nuclei` | Integrated DNA-stain intensity column. |
| `InputCol_Mean` | `Intensity_MeanIntensity_Nuclei` | Mean intensity column. |
| `S_ThresholdCells` | `200` | Minimum valid nucleus count for the low-cell-count QC flag; not an exclusion criterion. |
| `G1BinMinModifier` | `2` | Number of inter-peak intervals below G1 defining its lower gate. |
| `G1BinMaxModifier` | `2` | Number of intervals above G1 defining its upper gate. |
| `G2BinMinModifier` | `2` | Number of intervals below G2 defining its lower gate. |
| `G2BinMaxModifier` | `3` | Number of intervals above G2 defining its upper gate. |
| `MinThreshold` | `1` | Lower candidate threshold limit in scaled units. |
| `MaxThreshold` | `4` | Upper candidate threshold limit in scaled units. |
| `ThresholdStep` | `0.2` | Candidate threshold grid spacing. |
| `MaxIterations` | `100` | Maximum number of candidate thresholds evaluated in the search. |
| `HistogramBreaks` | `100` | Requested histogram break count (R may choose a different actual number of bins). |
| `Background` | `0` | Constant integrated-intensity background offset; verify that this is appropriate for the input data. |
| `MinG2Ratio` | `1.6` | Minimum accepted observed G2:G1 peak ratio before empirical correction. |
| `ExpectedG2Ratio` | `1.9` | Empirical ratio used to estimate G2 if correction is needed. |

## Classification categories

| Category | Assignment rule in scaled intensity units |
|---|---|
| subG1 | Below `G1Min`. |
| G1 | From `G1Min` through `G1Max`, inclusive. |
| S | Between `G1Max` and `G2Min`, exclusive. |
| G2 | From `G2Min` through `G2Max`, inclusive. |
| postG2 | Above `G2Max`. |

## Outputs

The function returns a named list:

| Output | Description |
|---|---|
| `ProcessedData` | Original nuclear measurements with `MeanScaled`, `IntegratedScaled` and `CellCycleStage` columns. Unclassified nuclei have missing stage assignments. |
| `PercentSummary` | Group-level percentages (`PercentageSubG1`, `PercentageG1`, `PercentageS`, `PercentageG2`, `PercentagePostG2`) and total, valid and classified nucleus counts. Percentages are missing when no nuclei can be classified. |
| `FlagWarnings` | Stage-distribution flags, low-cell-count and G2-correction indicators, threshold convergence and classification status, and QC notes. |
| `Diagnostics` | Nucleus counts, initial/final threshold, final skewness, peak estimates in scaled and original units, observed and final G2:G1 ratios, peak-correction status and classification boundaries. |

## Quality control

The function flags distributions outside the following empirical ranges: subG1 >5%, G1 <20% or >60%, S <15% or >40%, G2 <10% or >40%, and postG2 >5%. It also flags low cell counts, failed threshold convergence and empirical G2 peak corrections. These flags are intended for inspection, not automatic exclusion; treatment-induced cell cycle arrest may produce genuine out-of-range values.

Inspect intensity histograms and gates for each group before interpreting results. 
```

## Limitations and statistical analysis

- Histogram-based gates are empirical and sensitive to image quality, population composition, outliers and parameter settings. An estimated G2 peak does not demonstrate that a G2 population is present.
- DNA content alone cannot distinguish G0 from G1 or G2 from mitosis, establish active DNA synthesis, or establish apoptosis from subG1 measurements. PostG2 measurements may include polyploid nuclei or segmentation artefacts.
- Independent group-level peak fitting may be unreliable in strongly arrested populations. Inspect matched control histograms and consider independent validation, such as EdU incorporation, where available.
- The function provides descriptive cell counts and percentages, not inferential statistics. For treatment comparisons, summarize each independent biological replicate separately rather than treating individual nuclei as independent replicates.
- 

## Citation and contact

If using this function, please cite the associated manuscript. For questions, contact corresponding authors.
