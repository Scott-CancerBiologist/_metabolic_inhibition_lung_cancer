# CellProfiler image analysis pipeline

## Overview

This repository contains the CellProfiler image analysis pipeline used to generate quantitative microscopy data for our study investigating the effects of glutaminase inhibition on radiosensitivity and DNA damage response signaling in KEAP1-mutant lung cancer. The pipeline was developed to automate nuclei segmentation and quantitative analysis of fluorescence microscopy images, enabling reproducible analysis across experimental conditions.

CellProfiler (version 4.2.1)

Input images

The pipeline was designed to analyse fluorescence microscopy images acquired under consistent imaging conditions. Input images should be organised according to the appropriate experimental conditions and fluorescence channels. Image naming conventions and channel assignments may need to be adjusted depending on the user's image acquisition system.

## Analysis workflow

The pipeline performs the following steps, where applicable:

1. Import and organize microscopy images.

2. Assign fluorescence channels and extract image metadata.

3. Identify and segment nuclei or other cellular structures.

4. Identify fluorescent objects or regions of interest.

5. Quantify object counts and fluorescence intensity.

6. Associate measurements with individual cells.

7. Save images of segmented nuclei for quality control

7. Export quantitative measurements.

Instructions for use

1. Install CellProfiler.

2. Download the .cppipe pipeline file from this repository.

3. Open CellProfiler and import the pipeline.

4. Add the microscopy images to the image list.

5. Verify image naming conventions, metadata and fluorescence channel assignments.

6. Specify the output directory.

7. Use Test Mode to verify segmentation and object identification.

8. Run the complete pipeline by selecting Analyze Images.

## Output

Nuclei images overlayed with nuclei segmentation mask.

Quantitative measurements are exported for downstream data processing and statistical analysis.

Individual cellular measurements can be summarized by experimental condition and biological replicate, as appropriate.
