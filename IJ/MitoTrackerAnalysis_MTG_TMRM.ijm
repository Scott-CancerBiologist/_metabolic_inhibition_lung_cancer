//Author: Scott Bright
//Date updated: 20241021



//ideas

// 2. Need to display thesholded and nuclei images next to each other for initial segmentation
// 3. Count number of nuclei in a segmented cell

ImageArray = newArray();
CellArray_Label = newArray();
CellArray_CellArea = newArray();

CellArray_CellMean_MTG_Decon = newArray();
CellArray_CellMean_TMRM_Decon = newArray();
CellArray_CellSD_MTG_Decon = newArray();
CellArray_CellSD_TMRM_Decon = newArray();

CellArray_CellMean_MTG_BKG = newArray();
CellArray_CellMean_TMRM_BKG = newArray();
CellArray_CellSD_MTG_BKG = newArray();
CellArray_CellSD_TMRM_BKG = newArray();



CellArray_Count_MTG = newArray();
CellArray_TotalArea_MTG = newArray();
CellArray_AverageSize_MTG = newArray();
CellArray_PercentageArea_MTG = newArray();
CellArray_Circ_MTG = newArray();
CellArray_Solidity_MTG = newArray();

CellArray_Count_TMRM = newArray();
CellArray_TotalArea_TMRM = newArray();
CellArray_AverageSize_TMRM = newArray();
CellArray_PercentageArea_TMRM = newArray();
CellArray_Circ_TMRM = newArray();
CellArray_Solidity_TMRM = newArray();

ColocalizedArray_Number = newArray();
ColocalizedArray_AverageSize = newArray();
ColocalizedArray_Area = newArray();
ColocalizedArray_PercentArea = newArray();


CellArray_NumOfJunctions = newArray();
CellArray_NumOfRidges = newArray();

MitoArray_Label = newArray();

MitoArray_Length = newArray();
MitoArray_MeanWidth = newArray();


close("*");

run("Set Measurements...", "area mean standard modal min center perimeter bounding shape integrated median skewness kurtosis area_fraction display redirect=None decimal=1");


if (isOpen("Threshold")) {
	close("Threshold");
}

if (isOpen("B&C")) {
	close("B&C");
}

if (isOpen("ROI Manager")) {
	close("ROI Manager");
}

PSFPath = getDir("Chose PSF image path");

dir = getDir("Choose image directory");

images = getFileList(dir);





chann = newArray("C=0", "C=1", "C=2");
Dialog.create("Assign channels");
Dialog.addChoice("DAPI", chann);
Dialog.addChoice("MTG", chann);
Dialog.addChoice("TMRM", chann);
Dialog.show();
	
nuclei = Dialog.getChoice();
mtg = Dialog.getChoice();
tmrm = Dialog.getChoice();


if (!File.isDirectory(dir+"\\Output")) {
	File.makeDirectory(dir+"\\Output");
}

for (i = 0; i < images.length; i++) {
	
	if(endsWith(images[i], ".czi")){
	
	run("Brightness/Contrast...");
	
	run("Bio-Formats Importer", "open=[" + dir + "\\" + images[i] + "] autoscale color_mode=Default rois_import=[ROI manager] split_channels view=[Standard ImageJ] stack_order=Default");
	
	
	selectWindow(images[i] + " - " + nuclei);
	DAPI = getImageID();
	DAPITitle = getTitle();
	//print(DAPI);
	
	selectWindow(images[i] + " - " + mtg);
	MT = getImageID();
	MTTitle = getTitle();
	//print(MT);
	
	selectWindow(images[i] + " - " + tmrm);
	TMRM = getImageID();
	TMRMTitle = getTitle();
	//print(DAPI);
	
	imageCalculator("OR create", DAPITitle, MTTitle);
	ToCrop = getImageID();
	ToCropTitle = getTitle();
	
	setTool("polygon");				
	waitForUser("Manually outline cells and add to ROI manager (press T to add to ROI manager)");
	
	close(ToCropTitle);
	//waitForUser;
	
	//selectImage(DAPI);
	//run("Duplicate...", " ");
	//DAPITh = getImageID();
	//run("Threshold...");
	//run("Brightness/Contrast...");
	//waitForUser("Adjust brightness/contrast and threshold to get cell boundary");
	//setAutoThreshold("Triangle dark no-reset");
	//run("Convert to Mask");
	//run("Fill Holes");
	//run("Watershed");
	//run("Analyze Particles...", "size=200-5000 include add");
	
	
	//Dialog.create("Happy with segmentation?");
	//Dialog.addCheckbox("Proceed", true);
	//Dialog.show();
	
	//proceed = Dialog.getCheckbox();
	
		//if (proceed == false) {
			//print(images [i] + " manually segmentated");
			
			//if (roiManager("count") >= 1) {

			//roiManager("deselect");
			//roiManager("delete");
			//}
			
			//selectImage(DAPITh);
			//run("Close");
			//selectImage(DAPI);
			//run("Duplicate...", "title=DAPITh");
			//DAPITh = getImageID();
					
			//run("Threshold...");
			//run("Brightness/Contrast...");
			
					
			//waitForUser("Adjust brightness and threshold and apply");
				
				//selectImage(DAPITh);
				//if (!is("binary")) {
					//waitForUser("Make sure to apply threshold");
				//}
				
				//run("Fill Holes");
				//run("Watershed");
				//run("Analyze Particles...", "size=200-5000 include add");
			
				//Dialog.create("Happy with segmentation?");
				//Dialog.addCheckbox("Proceed", true);
				//Dialog.show();

				//proceed = Dialog.getCheckbox();
					
					//if (proceed == false){
						
						//if (roiManager("count") >= 1) {

						//roiManager("deselect");
						//roiManager("delete");
						//}
						
						//selectImage(DAPITh);
						//run("Close");
						//selectImage(DAPI);
						//run("Duplicate...", "title=DAPITh");
						//DAPITh = getImageID();
						
						//setTool("polygon");				
						//waitForUser("Manually outline cells and add to ROI manager (press T to add to ROI manager)");
						//}
						
			//}
			
			
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////		
		
		NoOfCells = roiManager("count");
		
		image = " -image platform " + images[i] + " - " + mtg;
		psf = " -psf file " + PSFPath + "\\PSF_MTG.tif";
		algorithm = " -algorithm RIF 0.1000";
		parameters = "";
		parameters += " -monitor no";
		run("DeconvolutionLab2 Run", image + psf + algorithm + parameters);
		
		//ImageProcessing
		selectWindow("Final Display of RIF");
		rename("Deconvolved_MT");
		Deconvolved_MT = getImageID();
		
		
		run("Duplicate...", "title=MT_BKGSubtract");
		run("Median...", "radius=1");
		MT_SubBKGID = getImageID(); 
		run("Subtract Background...", "rolling=20");
		
		run("Duplicate...", "title=ToSave_MT");
		saveAs("PNG", dir + "\\Output\\" + MTTitle + "_Processed.png");
		close();	
		
		selectImage(MT_SubBKGID);
		run("Duplicate...", "title=MTUnsharpMask");
		MT_Unsharp = getImageID();
		run("Unsharp Mask...", "radius=20 mask=0.2"); 
		
		
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////			
		
		image = " -image platform " + images[i] + " - " + tmrm;
		psf = " -psf file " + PSFPath + "\\PSF_TMRM.tif";
		algorithm = " -algorithm RIF 0.1000";
		parameters = "";
		parameters += " -monitor no";
		run("DeconvolutionLab2 Run", image + psf + algorithm + parameters);
		
		//ImageProcessing
		selectWindow("Final Display of RIF");
		rename("Deconvolved_TMRM");
		Deconvolved_TMRM = getImageID();		
		
		run("Duplicate...", "title=TMRM_BKGSubtract");
		run("Median...", "radius=1");
		TMRM_SubBKGID = getImageID(); 
		run("Subtract Background...", "rolling=20");
		
		run("Duplicate...", "title=ToSave_TMRM");
		saveAs("PNG", dir + "\\Output\\" + TMRMTitle + "_Processed.png");
		close();
		
		selectImage(TMRM_SubBKGID);
		run("Duplicate...", "title=TMRMUnsharpMask");
		TMRM_Unsharp = getImageID();
		run("Unsharp Mask...", "radius=20 mask=0.2"); 
		
		
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////			

		//run("Duplicate...", "title=LocalContrast");
		//run("Enhance Local Contrast (CLAHE)");
		
		
		
		//waitForUser("UnsharpMask");	
			
			if (NoOfCells > 1) {
				
				print(NoOfCells + " cells detected in " + images[i]);
				
				for (roi = 0; roi < NoOfCells; roi++) {
					
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//process mitotracker image



					selectImage(Deconvolved_MT);
					roiManager("select", roi);
					roiManager("Measure");
					
					ImageArray = Array.concat(ImageArray,images[i]);
					CellArray_Label = Array.concat(CellArray_Label, getResultLabel(0));
					CellArray_CellArea = Array.concat(CellArray_CellArea, getResult("Area", 0));
					
					CellArray_CellMean_MTG_Decon = Array.concat(CellArray_CellMean_MTG_Decon, getResult("Mean", 0));
					CellArray_CellSD_MTG_Decon = Array.concat(CellArray_CellSD_MTG_Decon, getResult("StdDev", 0));
					
					selectImage(MT_SubBKGID);
					roiManager("select", roi);
					roiManager("Measure");

					CellArray_CellMean_MTG_BKG = Array.concat(CellArray_CellMean_MTG_BKG, getResult("Mean", 1));
					CellArray_CellSD_MTG_BKG = Array.concat(CellArray_CellSD_MTG_BKG, getResult("StdDev", 1));
					
					selectWindow("Results");
					close("Results");
					
//process TMRM image

					selectImage(Deconvolved_TMRM);
					roiManager("Select", roi);
					roiManager("Measure");
					
					CellArray_CellMean_TMRM_Decon = Array.concat(CellArray_CellMean_TMRM_Decon,getResult("Mean", 0));
					CellArray_CellSD_TMRM_Decon = Array.concat(CellArray_CellSD_TMRM_Decon,getResult("StdDev", 0));
					
					selectImage(TMRM_SubBKGID);
					roiManager("select", roi);
					roiManager("Measure");
					
					CellArray_CellMean_TMRM_BKG = Array.concat(CellArray_CellMean_TMRM_BKG, getResult("Mean", 1));
					CellArray_CellSD_TMRM_BKG = Array.concat(CellArray_CellSD_TMRM_BKG, getResult("StdDev", 1));
					
					selectWindow("Results");
					close("Results");


//images to stack
					selectImage(MT_Unsharp);
					run("Duplicate...", " ");
					rename(MTTitle + "_ToCrop");
					
					selectImage(TMRM_Unsharp);
					run("Duplicate...", " ");
					rename(TMRMTitle + "_ToCrop");
					
					run("Images to Stack", "  title=ToCrop use");
					roiManager("select", roi);
					run("Crop");
					run("Clear Outside", "stack");
	
//stack to images
					selectImage("Stack");
					run("Stack to Images");
					
//process MTG mitochondria

					selectWindow(MTTitle + "_ToCrop");					
					run("Duplicate...", " ");
					rename(MTTitle + "_ToTh");
					run("8-bit");
					setAutoThreshold("Moments dark no-reset");
					run("Threshold...");

					waitForUser("Adjust threshold");
					
					run("Convert to Mask");
					run("Analyze Particles...", "size=10-Infinity summarize");
					
					IJ.renameResults("Summary","Results");
					
					CellArray_Count_MTG = Array.concat(CellArray_Count_MTG, getResult("Count", 0));
					CellArray_TotalArea_MTG = Array.concat(CellArray_TotalArea_MTG, getResult("Total Area", 0));
					CellArray_AverageSize_MTG = Array.concat(CellArray_AverageSize_MTG, getResult("Average Size",0));
					CellArray_PercentageArea_MTG = Array.concat(CellArray_PercentageArea_MTG, getResult("%Area", 0));
					CellArray_Circ_MTG = Array.concat(CellArray_Circ_MTG, getResult("Circ.", 0));
					CellArray_Solidity_MTG = Array.concat(CellArray_Solidity_MTG, getResult("Solidity", 0));
					
					selectWindow("Results");
					close("Results");
					
					
//process TMRM mitochondria				
					
//waitForUser("Start of TMRM");
					
					selectWindow(TMRMTitle + "_ToCrop");
					run("Duplicate...", " ");
					rename(TMRMTitle + "_ToTh");
					
//waitForUser("Duplicate and rename");					
					
					run("8-bit");
					setAutoThreshold("Moments dark no-reset");
					run("Threshold...");

					waitForUser("Adjust threshold");
										
					run("Convert to Mask");
					run("Analyze Particles...", "size=10-Infinity summarize");
					
					IJ.renameResults("Summary","Results");
					
					CellArray_Count_TMRM = Array.concat(CellArray_Count_TMRM, getResult("Count", 0));
					CellArray_TotalArea_TMRM = Array.concat(CellArray_TotalArea_TMRM, getResult("Total Area", 0));
					CellArray_AverageSize_TMRM = Array.concat(CellArray_AverageSize_TMRM, getResult("Average Size",0));
					CellArray_PercentageArea_TMRM = Array.concat(CellArray_PercentageArea_TMRM, getResult("%Area", 0));
					CellArray_Circ_TMRM = Array.concat(CellArray_Circ_TMRM, getResult("Circ.", 0));
					CellArray_Solidity_TMRM = Array.concat(CellArray_Solidity_TMRM, getResult("Solidity", 0));


					selectWindow("Results");
					close("Results");
					
					
					
//colocalization	
					imageCalculator("Multiply create", MTTitle + "_ToTh",TMRMTitle + "_ToTh");
					rename("Coloc");
					run("Analyze Particles...", "size=10-Infinity summarize");
					
					IJ.renameResults("Summary","Results");
				
					ColocalizedArray_Number = Array.concat(ColocalizedArray_Number, getResult("Count", 0));
					ColocalizedArray_Area = Array.concat(ColocalizedArray_Area, getResult("Total Area", 0));
					ColocalizedArray_AverageSize = Array.concat(ColocalizedArray_AverageSize, getResult("Average Size", 0));
					ColocalizedArray_PercentArea = Array.concat(ColocalizedArray_PercentArea, getResult("%Area", 0));
					
					selectWindow("Results");
					close("Results");
					
					selectWindow("Coloc");
					close("Coloc");
					
					selectWindow(MTTitle + "_ToTh");
					close(MTTitle + "_ToTh");
					
					selectWindow(TMRMTitle + "_ToTh");
					close(TMRMTitle + "_ToTh");
					
					selectWindow(TMRMTitle + "_ToCrop");
					close(TMRMTitle + "_ToCrop");
					
					
//ridge detection					
					
					
					
					selectWindow(MTTitle + "_ToCrop");
					//run("Duplicate...", "title=ToMask");
					//roiManager("select", roi);
					
					roiManager("select", roi);				
					run("Enlarge...", "enlarge=-3");	
					roiManager("Add");
					roiManager("show none");
					
				
					selectWindow(MTTitle + "_ToCrop");
					roiManager("select", NoOfCells);
					run("Create Mask");
					
					run("Invert");
					run("Create Selection");
					roiManager("Add");
					
					selectImage(MTTitle + "_ToCrop");
					roiManager("select", NoOfCells+1);
					run("Gaussian Blur...", "sigma=10");

				
					selectWindow("Mask");
					close("Mask");

					roiManager("select", NoOfCells+1);
					roiManager("Delete");
					
					roiManager("select", NoOfCells);
					roiManager("Delete");


					
					setOption("ScaleConversions", true);
					run("8-bit");
					//run("Ridge Detection");
					//run("Ridge Detection", "line_width=1 high_contrast=40 low_contrast=20 estimate_width displayresults make_binary method_for_overlap_resolution=NONE sigma=0.79 lower_threshold=2.21 upper_threshold=4.42 minimum_line_length=10 maximum=0");
					
					run("Ridge Detection", "line_width=1 high_contrast=0 low_contrast=0 estimate_width displayresults make_binary method_for_overlap_resolution=NONE sigma=0.8 lower_threshold=0 upper_threshold=5 minimum_line_length=5 maximum=0");
					
					if (isOpen("Results")) {
						selectWindow("Results");
						close("Results");
					}
					
					selectWindow("Junctions");
					IJ.renameResults("Junctions","Results");
					NJunc = nResults();
					CellArray_NumOfJunctions = Array.concat(CellArray_NumOfJunctions,NJunc);
					
					selectWindow("Results");
					close("Results");
					
					selectWindow("Summary");
					IJ.renameResults("Summary","Results");
					NRidges = nResults();
					CellArray_NumOfRidges = Array.concat(CellArray_NumOfRidges,NRidges);
					
						for (j = 0; j < NRidges; j++) {
						
							MitoArray_Label = Array.concat(MitoArray_Label, MTTitle + "_" + roi);
							MitoArray_Length = Array.concat(MitoArray_Length, getResult("Length", j));
							MitoArray_MeanWidth = Array.concat(MitoArray_MeanWidth, getResult("Mean line width", j));
							}
					
					selectWindow("Results");
					close("Results");
								
					selectWindow(MTTitle + "_ToCrop");
					close(MTTitle + "_ToCrop");
					
					

					
						if(isOpen(MTTitle + "_ToCrop Detected segments")){	
							selectWindow(MTTitle + "_ToCrop Detected segments");
							saveAs("PNG", dir + "\\Output\\" + MTTitle + "_roi" + roi  + "_MitoSegments" + ".png");
							close();
							}

								
				}//close roi loop
				
				roiManager("deselect");
				roiManager("delete");
				close("*");
			}		
			
			if (NoOfCells == 1) {
				print(NoOfCells + " cell detected in " + images[i]);

////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

					selectImage(Deconvolved_MT);
					roiManager("select", 0);
					roiManager("Measure");
					
					ImageArray = Array.concat(ImageArray,images[i]);
					CellArray_Label = Array.concat(CellArray_Label, getResultLabel(0));
					CellArray_CellArea = Array.concat(CellArray_CellArea, getResult("Area", 0));
					
					CellArray_CellMean_MTG_Decon = Array.concat(CellArray_CellMean_MTG_Decon, getResult("Mean", 0));
					CellArray_CellSD_MTG_Decon = Array.concat(CellArray_CellSD_MTG_Decon, getResult("StdDev", 0));
					
					selectImage(MT_SubBKGID);
					roiManager("select", 0);
					roiManager("Measure");

					CellArray_CellMean_MTG_BKG = Array.concat(CellArray_CellMean_MTG_BKG, getResult("Mean", 1));
					CellArray_CellSD_MTG_BKG = Array.concat(CellArray_CellSD_MTG_BKG, getResult("StdDev", 1));
					
					selectWindow("Results");
					close("Results");
					
					selectImage(Deconvolved_TMRM);
					roiManager("Select", 0);
					roiManager("Measure");
					
					CellArray_CellMean_TMRM_Decon = Array.concat(CellArray_CellMean_TMRM_Decon,getResult("Mean", 0));
					CellArray_CellSD_TMRM_Decon = Array.concat(CellArray_CellSD_TMRM_Decon,getResult("StdDev", 0));
					
					selectImage(TMRM_SubBKGID);
					roiManager("select", 0);
					roiManager("Measure");
					
					CellArray_CellMean_TMRM_BKG = Array.concat(CellArray_CellMean_TMRM_BKG, getResult("Mean", 1));
					CellArray_CellSD_TMRM_BKG = Array.concat(CellArray_CellSD_TMRM_BKG, getResult("StdDev", 1));
					
					selectWindow("Results");
					close("Results");



//images to stack
					selectImage(MT_Unsharp);
					run("Duplicate...", " ");
					rename(MTTitle + "_ToCrop");
					
					selectImage(TMRM_Unsharp);
					run("Duplicate...", " ");
					rename(TMRMTitle + "_ToCrop");
					
					run("Images to Stack", "  title=ToCrop use");
					roiManager("select", 0);
					run("Crop");
					run("Clear Outside", "stack");

//stack to images					
					selectImage("Stack");
					run("Stack to Images");
					
//process MTG mitochondria

					selectWindow(MTTitle + "_ToCrop");					
					run("Duplicate...", " ");
					rename(MTTitle + "_ToTh");
					run("8-bit");
					setAutoThreshold("Moments dark no-reset");
					run("Threshold...");

					waitForUser("Adjust threshold");
					
					run("Convert to Mask");
					run("Analyze Particles...", "size=10-Infinity summarize");
					
					IJ.renameResults("Summary","Results");
					
					CellArray_Count_MTG = Array.concat(CellArray_Count_MTG, getResult("Count", 0));
					CellArray_TotalArea_MTG = Array.concat(CellArray_TotalArea_MTG, getResult("Total Area", 0));
					CellArray_AverageSize_MTG = Array.concat(CellArray_AverageSize_MTG, getResult("Average Size",0));
					CellArray_PercentageArea_MTG = Array.concat(CellArray_PercentageArea_MTG, getResult("%Area", 0));
					CellArray_Circ_MTG = Array.concat(CellArray_Circ_MTG, getResult("Circ.", 0));
					CellArray_Solidity_MTG = Array.concat(CellArray_Solidity_MTG, getResult("Solidity", 0));
					
					selectWindow("Results");
					close("Results");
					
//process TMRM mitochondria				
			
					selectWindow(TMRMTitle + "_ToCrop");		
					run("Duplicate...", " ");
					rename(TMRMTitle + "_ToTh");
					run("8-bit");
					setAutoThreshold("Moments dark no-reset");
					run("Threshold...");

					waitForUser("Adjust threshold");
										
					run("Convert to Mask");
					run("Analyze Particles...", "size=10-Infinity summarize");
					
					IJ.renameResults("Summary","Results");
					
					CellArray_Count_TMRM = Array.concat(CellArray_Count_TMRM, getResult("Count", 0));
					CellArray_TotalArea_TMRM = Array.concat(CellArray_TotalArea_TMRM, getResult("Total Area", 0));
					CellArray_AverageSize_TMRM = Array.concat(CellArray_AverageSize_TMRM, getResult("Average Size",0));
					CellArray_PercentageArea_TMRM = Array.concat(CellArray_PercentageArea_TMRM, getResult("%Area", 0));
					CellArray_Circ_TMRM = Array.concat(CellArray_Circ_TMRM, getResult("Circ.", 0));
					CellArray_Solidity_TMRM = Array.concat(CellArray_Solidity_TMRM, getResult("Solidity", 0));


					selectWindow("Results");
					close("Results");
					
//colocalization	
					imageCalculator("Multiply create", MTTitle + "_ToTh",TMRMTitle + "_ToTh");
					rename("Coloc");
					run("Analyze Particles...", "size=10-Infinity summarize");
					
					ColocalizedArray_Number = Array.concat(ColocalizedArray_Number, getResult("Count", 0));
					ColocalizedArray_Area = Array.concat(ColocalizedArray_Area, getResult("Total Area", 0));
					ColocalizedArray_AverageSize = Array.concat(ColocalizedArray_AverageSize, getResult("Average Size", 0));
					ColocalizedArray_PercentArea = Array.concat(ColocalizedArray_PercentArea, getResult("%Area", 0));
					
					selectWindow("Summary");
					close("Summary");
					
					selectWindow("Coloc");
					close("Coloc");
					
					selectWindow(MTTitle + "_ToTh");
					close(MTTitle + "_ToTh");
					
					selectWindow(TMRMTitle + "_ToTh");
					close(TMRMTitle + "_ToTh");
					
					selectWindow(TMRMTitle + "_ToCrop");
					close(TMRMTitle + "_ToCrop");



/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
					
//ridge detection					
					
					
					
					selectWindow(MTTitle + "_ToCrop");
					//run("Duplicate...", "title=ToMask");
					//roiManager("select", roi);
					
					roiManager("select", 0);				
					run("Enlarge...", "enlarge=-3");	
					roiManager("Add");
					roiManager("show none");
					
				
					selectWindow(MTTitle + "_ToCrop");
					roiManager("select", NoOfCells);
					run("Create Mask");
					
					run("Invert");
					run("Create Selection");
					roiManager("Add");
					
					selectImage(MTTitle + "_ToCrop");
					roiManager("select", NoOfCells+1);
					run("Gaussian Blur...", "sigma=10");

				
					selectWindow("Mask");
					close("Mask");

					roiManager("select", NoOfCells+1);
					roiManager("Delete");
					
					roiManager("select", NoOfCells);
					roiManager("Delete");


					
					setOption("ScaleConversions", true);
					run("8-bit");
					//run("Ridge Detection");
					//run("Ridge Detection", "line_width=1 high_contrast=40 low_contrast=20 estimate_width displayresults make_binary method_for_overlap_resolution=NONE sigma=0.79 lower_threshold=2.21 upper_threshold=4.42 minimum_line_length=10 maximum=0");
					
					run("Ridge Detection", "line_width=1 high_contrast=0 low_contrast=0 estimate_width displayresults make_binary method_for_overlap_resolution=NONE sigma=0.8 lower_threshold=0 upper_threshold=5 minimum_line_length=5 maximum=0");
					
					if (isOpen("Results")) {
						selectWindow("Results");
						close("Results");
					}
					
					selectWindow("Junctions");
					IJ.renameResults("Junctions","Results");
					NJunc = nResults();
					CellArray_NumOfJunctions = Array.concat(CellArray_NumOfJunctions,NJunc);
					
					selectWindow("Results");
					close("Results");
					
					selectWindow("Summary");
					IJ.renameResults("Summary","Results");
					NRidges = nResults();
					CellArray_NumOfRidges = Array.concat(CellArray_NumOfRidges,NRidges);
					
						for (j = 0; j < NRidges; j++) {
						
							MitoArray_Label = Array.concat(MitoArray_Label, MTTitle);
							MitoArray_Length = Array.concat(MitoArray_Length, getResult("Length", j));
							MitoArray_MeanWidth = Array.concat(MitoArray_MeanWidth, getResult("Mean line width", j));
							}
					
					selectWindow("Results");
					close("Results");
								
					selectWindow(MTTitle + "_ToCrop");
					close(MTTitle + "_ToCrop");
					
					

					
						if(isOpen(MTTitle + "_ToCrop Detected segments")){	
							selectWindow(MTTitle + "_ToCrop Detected segments");
							saveAs("PNG", dir + "\\Output\\" + MTTitle + "_MitoSegments" + ".png");
							close();
							}

				
				roiManager("deselect");
				roiManager("delete");
				close("*");

}
			
			
			if (NoOfCells < 1) {
				
				print("no cells detected in " + images[i]);
					
				
			}
		
		

		
		//waitForUser("Run deconvolution");
		
	close("*");
	
}

close("*");



}

if (isOpen("Results")) {
	close("Results");
}


if (isOpen("Threshold")) {
	close("Threshold");
}

if (isOpen("B&C")) {
	close("B&C");
}

if (isOpen("ROI Manager")) {
	close("ROI Manager");
}

Dialog.create("Save files as");
Dialog.addString("Save name for results", "");
Dialog.show();
SaveName = Dialog.getString();


Table.create("CellResults");

Table.setColumn("ImageID", ImageArray);
Table.setColumn("ID", CellArray_Label);

Table.setColumn("CellArea", CellArray_CellArea);

Table.setColumn("CellMeanIntensity_MTG_Decon", CellArray_CellMean_MTG_Decon);
Table.setColumn("CellSDIntensity_MTG_Decon", CellArray_CellSD_MTG_Decon);
Table.setColumn("CellMeanIntensity_MTG_BKG", CellArray_CellMean_MTG_BKG);
Table.setColumn("CellSDIntensity_MTG_BKG", CellArray_CellSD_MTG_BKG);

Table.setColumn("CellMeanIntensity_TMRM_Decon", CellArray_CellMean_TMRM_Decon);
Table.setColumn("CellSDIntensity_TMRM_Decon", CellArray_CellSD_TMRM_Decon);
Table.setColumn("CellMeanIntensity_TMRM_BKG", CellArray_CellMean_TMRM_BKG);
Table.setColumn("CellSDIntensity_TMRM_BKG", CellArray_CellSD_TMRM_BKG);

Table.setColumn("MitoThCount_MTG", CellArray_Count_MTG);
Table.setColumn("TotalMitoArea_MTG", CellArray_TotalArea_MTG);
Table.setColumn("AverageSize_MTG", CellArray_AverageSize_MTG);
Table.setColumn("PercentageArea_MTG", CellArray_PercentageArea_MTG);
Table.setColumn("Circ_MTG", CellArray_Circ_MTG);
Table.setColumn("Solidity_MTG", CellArray_Solidity_MTG);

Table.setColumn("MitoThCount_TMRM", CellArray_Count_TMRM);
Table.setColumn("TotalMitoArea_TMRM", CellArray_TotalArea_TMRM);
Table.setColumn("AverageSize_TMRM", CellArray_AverageSize_TMRM);
Table.setColumn("PercentageArea_TMRM", CellArray_PercentageArea_TMRM);
Table.setColumn("Circ_TMRM", CellArray_Circ_TMRM);
Table.setColumn("Solidity_TMRM", CellArray_Solidity_TMRM);

Table.setColumn("NumberOfColocalizedObjects", ColocalizedArray_Number);
Table.setColumn("ColocalizedObjectsAverageSize", ColocalizedArray_AverageSize);
Table.setColumn("ColocalizedObjectsArea", ColocalizedArray_Area);
Table.setColumn("ColocalizedObjectsPercentArea", ColocalizedArray_PercentArea);

Table.setColumn("NumOfJunctions", CellArray_NumOfJunctions);
Table.setColumn("NumOfRidges", CellArray_NumOfRidges);

selectWindow("CellResults");

saveAs("Measurements", dir+"\\Output\\" + SaveName + "_CellResults.csv");
run("Close");

Table.create("MitoResults");

Table.setColumn("ID", MitoArray_Label);
Table.setColumn("MitoLength", MitoArray_Length);
Table.setColumn("MitoWidth", MitoArray_MeanWidth);

selectWindow("MitoResults");
saveAs("Measurements", dir+"\\Output\\" + SaveName + "_MitoResults.csv");
run("Close");


