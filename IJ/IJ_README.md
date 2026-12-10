# MitoTracker Green and TMRM image analysis

## Overview

`MitoTrackerAnalysis_MTG_TMRM.ijm` is a semi-automated ImageJ macro for quantifying mitochondrial fluorescence and morphology in individual cells from multichannel fluorescence microscopy images. It was developed for the analysis of MitoTracker Green (MTG) and tetramethylrhodamine methyl ester (TMRM) staining. MTG fluorescence is used as a proxy for mitochondrial content and TMRM fluorescence as a membrane-potential-sensitive readout.

## Software requirements

- ImageJ or [Fiji](https://fiji.sc/ v2.14.0)
- Bio-Formats Importer (for Zeiss `.czi` images, v7.3.1)
- DeconvolutionLab2 (including the RIF algorithm, v2.1.2)
- Ridge Detection plugin

The current macro is optimized for windows style path separators (`\`).

## Required input files

| Input | Description |
|---|---|
| `*.czi` | Multichannel microscopy images containing DAPI, MTG and TMRM channels |
| `PSF_MTG.tif` | Point spread function (PSF) for MTG deconvolution |
| `PSF_TMRM.tif` | Point spread function (PSF) for TMRM deconvolution |

Place both PSF files in the same directory using the exact filenames above. Use PSFs appropriate to the original imaging configuration. Place the `.czi` files in a separate input directory; the macro processes files directly in that directory, not recursively. Channel identities are assigned interactively using the Bio-Formats channel labels `C=0`, `C=1` and `C=2`.


## Running the macro

1. Install Fiji/ImageJ and the required plugins.
2. Save any open work and start with an empty Results table and ROI Manager. The macro closes open images and analysis windows during execution.
3. Open the `.ijm` file in the ImageJ macro/script editor and run it.
4. Select the directory containing the two PSF images.
5. Select the directory containing the `.czi` microscopy images.
6. Assign the DAPI, MTG and TMRM channels in the channel selection dialog.
7. For each image, manually outline individual cells using the polygon selection tool on the combined DAPI/MTG image. Press `T` to add each cell to the ROI Manager. Confirm the dialog after all cells have been outlined.
8. For each cell, inspect and adjust the MTG and TMRM segmentation thresholds when prompted, then continue the analysis.
9. Enter a filename prefix when prompted at the end of the analysis.
10. Retrieve the CSV tables and processed images from the `Output` directory.

The macro is interactive, not a fully unattended batch pipeline. Images with no selected cell ROIs do not contribute cell-level measurements.

## Analysis workflow

1. **Image import:** Bio-Formats imports `.czi` images and separates the fluorescence channels.
2. **Cell selection:** A pixelwise OR image of DAPI and MTG is generated for manual cell outlining. The same cell ROIs are used for MTG and TMRM measurements.
3. **Deconvolution:** MTG and TMRM channels are independently deconvolved using DeconvolutionLab2 and channel-specific PSFs.
4. **Preprocessing:** Copies of the deconvolved images undergo median filtering and rolling-ball background subtraction. Additional copies undergo unsharp masking for segmentation.
5. **Cell-level intensity measurements:** Mean fluorescence intensity and within-ROI intensity standard deviation are measured on the deconvolved images and on the median-filtered, background-subtracted images.
6. **Mitochondrial segmentation:** The sharpened images are cropped to the cell ROI and pixels outside the ROI are cleared. Each channel is converted to 8-bit, initially thresholded using Moments, manually adjusted, and converted to a binary mask. Analyze Particles is used to quantify segmented objects.
7. **Mask overlap:** The MTG and TMRM binary masks are multiplied, and overlapping objects are quantified using Analyze Particles.
8. **Ridge detection:** The cropped MTG image is processed using an inward ROI adjustment and Gaussian blurring of the region outside the reduced ROI. Ridge Detection is used to quantify detected segments, junctions, lengths and widths.
9. **Export:** Cell-level and ridge-level measurements are saved to separate CSV files, together with processed channel images and detected-segment images when available.

## Image processing parameters

| Step | Setting in macro |
|---|---|
| Deconvolution | RIF, parameter `0.1000` |
| Median filter | Radius `1` |
| Background subtraction | Rolling ball `20` |
| Unsharp mask | Radius `20`, mask weight `0.2` |
| Segmentation | 8-bit; Moments (dark background), followed by manual adjustment |
| Analyze Particles | Size `10-Infinity` for MTG, TMRM and overlap masks |
| Ridge preprocessing | ROI enlargement `-3`; Gaussian sigma `10` |
| Ridge Detection | Line width `1`; sigma `0.8`; lower threshold `0`; upper threshold `5`; minimum line length `5`; maximum `0`; high and low contrast `0`; overlap resolution `NONE`; estimate width, display results and make binary enabled |

Values are reproduced from the macro's command arguments. Verify spatial calibration and plugin-specific units before interpreting sizes or lengths. The macro does not explicitly set image calibration.

## Output files

All outputs are written to `Output` within the selected image directory.

| File | Description |
|---|---|
| `<SaveName>_CellResults.csv` | One row per manually selected cell, with fluorescence, particle, overlap and ridge measurements |
| `<SaveName>_MitoResults.csv` | One row per detected MTG ridge, with segment length and mean line width |
| `<channel title>_Processed.png` | Deconvolved, median-filtered and background-subtracted channel image |
| `<MTG title>_roi<index>_MitoSegments.png` | Detected MTG segments for individual ROIs when available; the ROI suffix is omitted for single-cell images |

### Cell-level measurements

| Column(s) | Description |
|---|---|
| `ImageID`, `ID` | Source image filename and ImageJ measurement label |
| `CellArea` | Area of the manually outlined cell ROI |
| `CellMeanIntensity_MTG_Decon`, `CellMeanIntensity_TMRM_Decon` | Mean intensity of the deconvolved channels |
| `CellSDIntensity_MTG_Decon`, `CellSDIntensity_TMRM_Decon` | Within-ROI intensity SD of the deconvolved channels |
| `CellMeanIntensity_MTG_BKG`, `CellMeanIntensity_TMRM_BKG` | Mean intensity following deconvolution, median filtering and background subtraction |
| `CellSDIntensity_MTG_BKG`, `CellSDIntensity_TMRM_BKG` | Within-ROI intensity SD after the same preprocessing |
| `MitoThCount_MTG`, `MitoThCount_TMRM` | Number of thresholded particles in each channel |
| `TotalMitoArea_MTG`, `TotalMitoArea_TMRM` | Total segmented particle area |
| `AverageSize_MTG`, `AverageSize_TMRM` | Mean particle area |
| `PercentageArea_MTG`, `PercentageArea_TMRM` | ImageJ particle-summary area percentage |
| `Circ_MTG`, `Circ_TMRM` | Particle-summary circularity |
| `Solidity_MTG`, `Solidity_TMRM` | Particle-summary solidity |
| `NumberOfColocalizedObjects` | Number of segmented overlapping objects |
| `ColocalizedObjectsAverageSize` | Mean overlapping object area |
| `ColocalizedObjectsArea` | Total overlapping object area |
| `ColocalizedObjectsPercentArea` | ImageJ particle-summary overlap area percentage |
| `NumOfJunctions` | Number of rows in the Ridge Detection Junctions table |
| `NumOfRidges` | Number of rows in the Ridge Detection Summary table |

### Ridge-level measurements

| Column | Description |
|---|---|
| `ID` | MTG image title, with ROI index appended for multicell images |
| `MitoLength` | Detected ridge length |
| `MitoWidth` | Mean detected ridge line width |

Ridges and thresholded particles represent image-derived structures, not necessarily individual mitochondria.

## Downstream analysis and interpretation

The macro exports MTG and TMRM intensities separately; it does **not** calculate the TMRM/MTG ratio, treatment-level normalization, cell-level integrated fluorescence outputs or statistical comparisons. If using a TMRM/MTG ratio, calculate it downstream from matched cell-level measurements, explicitly specifying which intensity columns were used and handling zero denominators. This ratio is a relative fluorescence readout rather than an absolute membrane potential measurement.

Mask overlap is a segmentation-based measure, not a Pearson or Manders colocalization coefficient. Particle-summary area percentages should not be assumed to represent fractions of the exact polygonal cell area; verify the measurement denominator before interpreting them.

## Quality control and reproducibility

- Use consistent image acquisition settings, appropriate PSFs and spatial calibration across comparable samples.
- Inspect manual ROIs, segmentation thresholds and detected segments for artefacts. Record manual threshold choices and save ROIs separately if exact reanalysis is required; the macro does not explicitly export these settings.
- Verify the CSV output against representative images, including images containing one cell or no detected ridges. The single-cell overlap branch handles the Results/Summary tables differently from the multicell branch, so confirm its output before relying on it.
- Retain source image filenames and experimental metadata so cells can be mapped to their independent biological replicates.


## Citation and contact

If using this workflow, please cite the associated manuscript and acknowledge the relevant ImageJ/Fiji plugins.


