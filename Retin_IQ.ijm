// --------------------------------------
// Lusca - modificated algorithm for quantification of FAG analysis
// Author: Iva Simunic
// Contact - e-mail: iva.simunic25@gmail.com, iva.simunic@mef.hr
// --------------------------------------

// Array and variable
setOption("ExpandableArrays", true);
array_image_data = newArray;
array_od = newArray;
var width_od = 0, height_od = 0, od = 0, resolution = 0, width_oval = 2000, height_oval = 1000, oval_ROI = 0, FAG_area = 0, ROI_area = 0;
var angle = 0, x1 = 0, x2 = 0, x3 = 0, x4 = 0, x5 = 0, x6 = 0, x7 = 0, x8 = 0, y1 = 0, y2 = 0, y3 = 0, y4 = 0, y5 = 0, y6 = 0, y7 = 0, y8 = 0;
var fullpath_image = "", start_image_title = "", analysisType = "", histogram_title = "";
var counter = 0, choice =0, n = 0;
var count = 0, area = 0, mean_intensity = 0, median_intensity = 0, skeleton_length = 0, skeleton_branching = 0, skeleton_length_single = 0, line_length = 0, mean_diameter = 0, median_diameter = 0, End_points = 0, Trees = 0;

// Image analysis setup
Dialog.create("Image Analysis Setup");
Dialog.addMessage("Please select the species and type of analysis to begin:");
Dialog.addRadioButtonGroup("Species", newArray("Mouse", "Human"), 1, 2, "Human");
Dialog.addMessage("If you need a tutorial on the required input data, please check the box below:");
Dialog.addCheckbox("Tutorial", false);
Dialog.addMessage("Next, select two folders:\n1. The folder where your images are stored.\n2. The folder where your classifiers for image analysis are saved or will be saved.");
Dialog.show();
species = Dialog.getRadioButton();
tutorial = Dialog.getCheckbox();
image_location = getDirectory("Select the folder containing your images:");
classifier_location = getDirectory("Select the folder containing your classifiers:");
list_images = getFileList(image_location);

// Human analysis data
if (species == "Human") {
	Dialog.create("Image Resolution");
	Dialog.addRadioButtonGroup("Analysis Type", newArray("Whole retina", "Single vessel"), 1, 2, "Whole retina");
	Dialog.addNumber("Resolution (µm/pixel):", 14);
	Dialog.addMessage("Check the box below to adjust the Oval ROI size (only applicable for Whole retina analysis):");
	Dialog.addCheckbox("Adjust Oval ROI size", false);
	Dialog.show();
	analysisType = Dialog.getRadioButton();
	resolution = Dialog.getNumber();
	oval_ROI = Dialog.getCheckbox();
}

// ROI adjustments
if (oval_ROI == 1) {
	fullpath_image = image_location + list_images[0];
	open(fullpath_image);
	setTool("oval");
	makeOval(1, 1, 2000, 1000);	
	waitForUser("Adjust the oval to fit the area you want to analyze, then click OK to continue.");
	getSelectionBounds(x, y, width, height);
	width_oval = width;
	height_oval = height;
}

run("Threshold...");

// Tutorial with the input for image analysis
if (tutorial == 1) {
	fullpath_image = image_location + list_images[0];
	open(fullpath_image);
	start_image_title = getTitle();

	// Scale setting
	ScaleSetting(start_image_title, species, analysisType, resolution);
	run("Set Measurements...", "  redirect=None decimal=3");
	close(start_image_title);

	for (i = 1; i <= 2; i+=1) {
		open(fullpath_image);
		start_image_title = getTitle();
		
		// ROI selection
		run("8-bit");
		if (species == "Mouse" || analysisType == "Single vessel") {
			setTool("polygon");
			selectWindow(start_image_title);
			if (species == "Mouse") {
				waitForUser("Please select the ROI for arteries and veins first, followed by the ROI for capillaries.\nTrainable Weka Segmentation will open afterward.");
			}
			else {
				waitForUser("Please select the ROI for arteries and veins first. \nTrainable Weka Segmentation will open afterward.");
			}
			setBackgroundColor(0, 0, 0);
			run("Clear Outside");
			run("Select None");
			if (species == "Mouse") {
				run("Enhance Local Contrast (CLAHE)", "blocksize=50 histogram=256 maximum=3 mask=*None* fast_(less_accurate)");
			}
		}
		
		run("Trainable Weka Segmentation");
		wait(2000);
		TWS=getTitle();
		selectWindow(TWS);
		
		// Classifier formation
		call("trainableSegmentation.Weka_Segmentation.changeClassName", "0", "angio");
		call("trainableSegmentation.Weka_Segmentation.changeClassName", "1", "background");
		waitForUser("Please create and save your classifier.\nAdjust input parameters as needed in settings.\nWhen done, press OK to proceed.");
		if (i == 1) {
			Dialog.create("Classifier");
			Dialog.addString("Arterioles & Venules classifier:", "classifier_a&v_exp4_1.model");
			Dialog.show();
		    classifier_name_av = Dialog.getString();
		} 
		else {
			Dialog.create("Classifier");
			Dialog.addString("Capillaries classifier:", "classifier_c_exp2_3.model");
			Dialog.show();
			classifier_name_c = Dialog.getString();
		}
		call("trainableSegmentation.Weka_Segmentation.getProbability");
		selectWindow("Probability maps");
		setSlice(1);
		run("Duplicate...", "title=START");
		
		// Intensity threshold
		run("Threshold...");
		setOption("BlackBackground", true);
		waitForUser("Please adjust the threshold.\nPress OK when ready to proceed with these settings.");
		getThreshold(min_thr, max_thr);
		array_image_data[10+i] = min_thr;
		array_image_data[20+i] = max_thr;
		setOption("BlackBackground", true);
		setThreshold(min_thr, max_thr);
		run("Convert to Mask");
		resetThreshold;
		if (species == "Mouse" || analysisType == "Single vessel") {
			if (i == 1) {
				run("Close-");
			}
			run("Fill Holes");
		}
		
		// Area threshold
		particle_set = 0;
		while (particle_set == 0) {
			setTool("wand");
			run("Set Measurements...", "area redirect=None decimal=3");
			run("Clear Results");
			waitForUser("The following steps for area adjustment will repeat.\nYou can now use the Wand tool and press Ctrl+M to help estimate the area.\nOnce you're ready, press OK to enter the values.");
			Dialog.create("Area");
			Dialog.addMessage("Please enter the minimum and maximum particle recognition area.");
			Dialog.addNumber("                                Minimum particle area:", "0");
			Dialog.addNumber("                                Maximum particle area:", "99999");
			Dialog.show();
			Min = Dialog.getNumber();
			Max = Dialog.getNumber();
			run("Select None");
			run("Analyze Particles...", "size=" + Min + "-" + Max + " show=Masks");
			mask_title = getTitle();
			Dialog.create("Check Masked Image");
			Dialog.addMessage("Please check the masked image for the result.\nIf satisfied with the result, check the box below and press OK.");
			Dialog.addCheckbox("Proceed with these settings", false);
			Dialog.show();
			particle_set = Dialog.getCheckbox();
			close(mask_title);
		}
		array_image_data[30+i] = Min;
		array_image_data[40+i] = Max;	
		
		// Histogram parameters
		if (i == 1) {
			run("Analyze Particles...", "size=" + Min + "-" + Max + " show=Masks");
			image = getTitle();				
			run("Duplicate...", "title=W1 duplicate");
			run("Duplicate...", "title=W2 duplicate");
			selectWindow("W1");
			run("Local Thickness (masked, calibrated, silent)");
			W1 = getTitle();
			selectWindow("W2");
			run("Skeletonize (2D/3D)");
			run("32-bit");
			setAutoThreshold("Default dark");
			setThreshold(1.00, 1e30);
			run("NaN Background");
			run("Subtract...", "value=255");
			W2 = getTitle();
			imageCalculator("Add create", W2, W1);			
			histogram_title = getTitle();
			width_set = 0;
			while (width_set == 0) {
				Dialog.create("Width");
				Dialog.addMessage("The following step is repeated to help you adjust input values for histogram and width analysis.");
				Dialog.addNumber("                                             Number of bins:", "3");
				Dialog.addNumber("                                             Minimum histogram number:", "0");
				Dialog.addNumber("                                             Maximum histogram number:", "9");
				Dialog.show();						
				Bin_number = Dialog.getNumber();
				X_min = Dialog.getNumber();
				X_max = Dialog.getNumber();
				run("Clear Results");
				Histogram(histogram_title, Bin_number, X_min, X_max);
				run("Histogram", "bins=" + Bin_number + " x_min=" + X_min + " x_max=" + X_max + " y_max=Auto");
				histogram = getTitle();
				Dialog.create("Check Histogram and Results Table");
				Dialog.addMessage("Please check histogram and result table.\nIf satisfied with the result, check the box below and press OK.");
				Dialog.addCheckbox("Proceed with these settings", false);
				Dialog.show();
				width_set = Dialog.getCheckbox();
				close(histogram);
				close("Results");
			}
		}
		if (species == "Human") {
			i++;
		}
		Close();
	}
}

// Input for image analysis
else {
	Dialog.create("INPUT INFORMATION");
	Dialog.addMessage("                           CLASSIFIER");
	Dialog.addString("Arterioles & Venules classifier:", "classifier_a&v_exp4_1.model");
	if (species == "Mouse") {
		Dialog.addString("Capillaries classifier:", "classifier_c_exp2_3.model");
	}
	Dialog.addMessage("           ARTERIOLES AND VENULES");
	Dialog.addNumber("Minimum threshold:", "0.45");
	Dialog.addNumber("Maximum threshold:", "1");
	Dialog.addNumber("Minimum particle area:", "1");
	Dialog.addNumber("Maximum particle area:", "99999");
	Dialog.addMessage("                           HISTOGRAM");
	Dialog.addNumber("Histogram bin number:", "3");
	Dialog.addNumber("Minimum X value:", "0");
	Dialog.addNumber("Maximum X value:", "0.6");
	if (species == "Mouse") {
		Dialog.addMessage("                         CAPILLARIES");
			Dialog.addNumber("Minimum threshold:", "0.2");
		Dialog.addNumber("Maximum threshold:", "1");
		Dialog.addNumber("Minimum particle area:", "0");
		Dialog.addNumber("Maximum particle area:", "99999");
	}
	Dialog.show();
	classifier_name_av= Dialog.getString();
	if (species == "Mouse") {
		classifier_name_c = Dialog.getString();
	}
	array_image_data[11] = Dialog.getNumber();
	array_image_data[21] = Dialog.getNumber();
	array_image_data[31] = Dialog.getNumber();
	array_image_data[41] = Dialog.getNumber();	
	Bin_number = Dialog.getNumber();
	X_min = Dialog.getNumber();
	X_max = Dialog.getNumber();
	if (species == "Mouse") {
		array_image_data[12] = Dialog.getNumber();
		array_image_data[22] = Dialog.getNumber();
		array_image_data[32] = Dialog.getNumber();
		array_image_data[42] = Dialog.getNumber();
	}
}

// Results folders
if (analysisType == "Whole retina") {
	results_location = image_location + "/Results - whole retina analysis/";
	File.makeDirectory(results_location);
}
else {
	results_location_arteries = image_location + "/Results - arterioles/";
	File.makeDirectory(results_location_arteries);
	results_location_veins = image_location + "/Results - venules/";
	File.makeDirectory(results_location_veins);
	if (species == "Mouse") {
		results_location_capillaries = image_location + "/Results - capillaries/";
		File.makeDirectory(results_location_capillaries);
	}
}

// Text file with input parameters
print("--- INPUT PARAMETERS ---");
print("");
print("Analysed species: " + species);
if (species == "Human") {
	print("Analysis type: " + analysisType);
	print("Resolution: " + resolution);
}
print("");
print("CLASSIFIER INPUT");
print("Arterioles & Venules classifier: " + classifier_name_av);
if (species == "Mouse") {
	print("Capillaries classifier: " + classifier_name_c);
}
print("");
print("ARTERIOLES AND VENULES INPUT");
print("Thresholds: min = " + array_image_data[11] + ", max = " + array_image_data[21]);
print("Particle area: min = " + array_image_data[31] + ", max = " + array_image_data[41]);
print("Histogram: bins = " + Bin_number + ", Xmin = " + X_min + ", Xmax = " + X_max);
print("");
if (species == "Mouse") {
	print("CAPILLARIES INPUT");
	print("Thresholds: min = " + array_image_data[12] + ", max = " + array_image_data[22]);
	print("Particle area: min = " + array_image_data[32] + ", max = " + array_image_data[42]);
}
saveAs("Text", image_location+ File.separator +"Input parameters.txt");

// --------------------------------------
// MAIN
// --------------------------------------

// ROIs selection for Human, Whole retina analysis
if (species == "Human" && analysisType == "Whole retina") {
	for (s = 1; s <= list_images.length; s+=1) {
		fullpath_image = image_location + list_images[s-1];
		open(fullpath_image);
		start_image_title = getTitle();
		ScaleSetting(start_image_title, species, analysisType, resolution);
		ROI();
		array_od[s-1] = od;
		roiManager("Save", results_location+start_image_title+" - RoiSet.zip");
		close("ROI Manager");
		close(start_image_title);
	}
}

for (i = 1; i <= list_images.length; i+=1) {
	// Opening image
	fullpath_image = image_location + list_images[i-1];
	open(fullpath_image);
	start_image_title = getTitle();
	
	// --------------------------------------
	// SINGLE VESSEL
	if (species == "Mouse" || analysisType == "Single vessel") {
		// Scale setting
		ScaleSetting(start_image_title, species, analysisType, resolution);
		close(start_image_title);
		
		// ARTERIOLES
		ROI_selection_macro_a = getBoolean("Would you like to do quantifications for arterioles?");
		n = 1;
		while (ROI_selection_macro_a == 1) {
			open(fullpath_image);
			start_image_title = getTitle();
		
			// ROI selection
			setTool("polygon");
			waitForUser("Please select ROI");
	
			// Image analysis
			ImageSegmentation(analysisType, start_image_title, classifier_location, classifier_name_av);
			OriginImage(analysisType, "AV", start_image_title, array_image_data[11], array_image_data[21], array_image_data[31], array_image_data[41]);
			saveAs("Tiff", results_location_arteries+start_image_title+ " - analysis " + (n) + " - origin image");
			title_origin_image = getTitle();
			Skeleton(title_origin_image);
		
			if (End_points < 2) {
				run("Options...", "iterations=3 count=1 black do=Dilate");
				run("Skeletonize (2D/3D)");
				run("Summarize Skeleton");
				IJ.renameResults("Skeleton Stats","Results");
				End_points = getResult("# End-points", 0);
			}
			if (End_points >= 2) {
				Tortuosity(analysisType, title_origin_image);
				Histogram(histogram_title, Bin_number, X_min, X_max);
				selectWindow("Results");
				saveAs("Results", results_location_arteries+start_image_title + " - analysis " + (n) + " - histogram list.csv");
				close("Results");
				run("Histogram", "bins=" + Bin_number + " x_min=" + X_min + " x_max=" + X_max + " y_max=Auto");
				saveAs("Tiff", results_location_arteries+start_image_title+ " - analysis " + (n) + " - histogram");	
				Close();
				ROI_selection_macro_a = getBoolean("Would you like to do more quantifications for arterioles?");				
				// Results table
				Results("Arteriole", n);
				counter++;
				n++;
			}
			else {
				waitForUser("Please make the selection again. \nExact endpoints could not be found.");
				ROI_selection_macro_a = 1;	
				Close();		
			}
		}
	
		// VENULES
		ROI_selection_macro_v = getBoolean("Would you like to do quantifications for venules?");
		n = 1;
		while (ROI_selection_macro_v == 1) {
			open(fullpath_image);
			start_image_title = getTitle();
		
			// ROI selection
			setTool("polygon");
			waitForUser("Please select ROI");
	
			// Image analysis
			ImageSegmentation(analysisType, start_image_title, classifier_location, classifier_name_av);
			OriginImage(analysisType, "AV", start_image_title, array_image_data[11], array_image_data[21], array_image_data[31], array_image_data[41]);
			saveAs("Tiff", results_location_veins+start_image_title+ " - analysis " + (n) + " - origin image");
			title_origin_image = getTitle();
			Skeleton(title_origin_image);
		
			if (End_points < 2) {
				run("Options...", "iterations=3 count=1 black do=Dilate");
				run("Skeletonize (2D/3D)");
				run("Summarize Skeleton");
				IJ.renameResults("Skeleton Stats","Results");
				End_points = getResult("# End-points", 0);
			}
			if (End_points >= 2) {
				Tortuosity(analysisType, title_origin_image);
				Histogram(histogram_title, Bin_number, X_min, X_max);
				selectWindow("Results");
				saveAs("Results", results_location_veins+start_image_title + " - analysis " + (n) + " - histogram list.csv");
				close("Results");
				run("Histogram", "bins=" + Bin_number + " x_min=" + X_min + " x_max=" + X_max + " y_max=Auto");
				saveAs("Tiff", results_location_veins+start_image_title+ " - analysis " + (n) + " - histogram");	
				Close();
				ROI_selection_macro_v = getBoolean("Would you like to do more quantifications for venules?");				
				// Results table
				Results("Venule", n);
				counter++;
				n++;
			}
			else {
				waitForUser("Please make the selection again. \nExact endpoints could not be found.");
				ROI_selection_macro_v = 1;	
				Close();		
			}
		}
	
		// CAPILLARIES
		if (species == "Mouse") {
			ROI_selection_mikro = getBoolean("Would you like to do quantifications for capillaries?");
			n = 1;
			while (ROI_selection_mikro == 1) {
				open(fullpath_image);
				start_image_title = getTitle();
		
				// ROI selection
				choice = getBoolean("Please select one option", "Manual ROI", "Predetermined ROI");
				if (choice == 1) {
					setTool("oval");
					waitForUser("Please select the FAG ROI");
					run("Clear Results");
					run("Set Measurements...", "area redirect=None decimal=3");
					run("Measure");
					FAG_area = getResult("Area", 0);
					close("Results");
					run("Select None");
					setTool("polygon");
					waitForUser("Please select the capillary ROI");
					run("Clear Results");
					run("Set Measurements...", "area redirect=None decimal=3");
					run("Measure");
					ROI_area = getResult("Area", 0);
					close("Results");
				}
				else {
					makePolygon(50,50,25,180,75,180);
					waitForUser("Please put ROI in appropriate position");
				}
		
				// Image analysis
				ImageSegmentation(analysisType, start_image_title, classifier_location, classifier_name_c);
				OriginImage(analysisType, "C", start_image_title, array_image_data[12], array_image_data[22], array_image_data[32], array_image_data[42]);
				saveAs("Tiff", results_location_capillaries+start_image_title+ " - analysis " + (n) + " - origin image");
				title_origin_image = getTitle();
				Skeleton(title_origin_image);
				Close();
				ROI_selection_mikro = getBoolean("Would you like to do quantifications for capillaries?");	
				// Results table
				Results("Capillary", n);
				counter++;
				n++;
			}
		}
	}
	
	// --------------------------------------
	// WHOLE RETINA
	if (analysisType == "Whole retina") {
		// Opening ROI Manager
		open(results_location + start_image_title + " - RoiSet.zip");
		od = array_od[i-1];
		run("Set Scale...", "distance=" + od + " known=1 unit=od global");

		ImageSegmentation(analysisType, start_image_title, classifier_location, classifier_name_av);
		OriginImage(analysisType, "AV", start_image_title, array_image_data[11], array_image_data[21], array_image_data[31], array_image_data[41]);
		saveAs("Tiff", results_location+start_image_title+" - origin image");
		title_origin_image = getTitle();
		run("Duplicate...", "title=MICROANEURYSMS");
		run("Duplicate...", "title=CAPILLARY");
		
		// Arterioles and Venules analysis
		Skeleton(title_origin_image);
		selectWindow("SKELETON");
		run("Duplicate...", "title=SKELETON_AV");
		Diameter(analysisType, title_origin_image);
		AV_title = getTitle();
		
		for (p = 1; p < 5; p++) {
			selectWindow(title_origin_image);
			run("Duplicate...", "title=origin_copy");
			roiManager("Select", p-1);
			run("Clear Outside");
			run("Select None");
			run("Set Measurements...", "area mean median redirect="+start_image_title+" decimal=3");
			run("Clear Results");
			run("Analyze Particles...", "size=[] show=Nothing summarize");
			IJ.renameResults("Summary","Results");
			area = getResult("Total Area", 0);
			close("Results");
			close("origin_copy");
			
			selectWindow("SKELETON_AV");
			run("Duplicate...", "title=skeleton_copy");
			roiManager("Select", p-1);
			run("Clear Outside");
			run("Select None");
			run("Summarize Skeleton");
			IJ.renameResults("Skeleton Stats","Results");
			skeleton_length = getResult("Total length", 0);
			skeleton_branching = getResult("# Branches", 0);
			close("Results");
			close("skeleton_copy");
	
			selectWindow(AV_title);
			run("Duplicate...", "title=a&v_copy");
			roiManager("Select", p-1);
			run("32-bit");
			run("Make Inverse");
			run("Set...", "value=NaN");
			run("Select None");
			histogram_title = getTitle();
			Histogram(histogram_title, Bin_number, X_min, X_max);
			selectWindow("Results");
			saveAs("Results", results_location+start_image_title + " - histogram list__arterioles and venules area " + p + ".csv");
			close("Results");
			run("Histogram", "bins=" + Bin_number + " x_min=" + X_min + " x_max=" + X_max + " y_max=Auto");
			saveAs("Tiff", results_location+start_image_title+ " - histogram_arterioles and venules area " + p);	
			close(start_image_title+ " - histogram_arterioles and venules area " + p + ".tif");
			close("a&v_copy");
			
			// Results table
			Results("Arterioles and Venules", p);
			counter++;
		}

		// Microaneurysms analysis
		for (m = 1; m < 6; m++) {
			selectWindow("MICROANEURYSMS");
			run("Duplicate...", "title=microaneurysms_copy");
			roiManager("Select", m+3);
			run("Clear Outside");
			run("Select None");
			run("Set Measurements...", "area mean median redirect="+start_image_title+" decimal=3");
			run("Clear Results");
			run("Analyze Particles...", "size=10-50 pixel circularity=0.70-1.00 show=Nothing summarize");
			IJ.renameResults("Summary","Results");
			area = getResult("Total Area", 0);
			count = getResult("Count", 0);
			close("Results");
			close("microaneurysms_copy");
			// Results table
			Results("Microaneurysms", m);
			counter++;
		}
		
		// Capillary area analysis
		selectWindow("CAPILLARY");
		run("32-bit");
		setAutoThreshold("Default dark");
		setThreshold(0, 1);
		run("NaN Background");
		imageCalculator("Add create", "CAPILLARY", start_image_title);
		capillary_title = getTitle();
		
		for (m = 1; m < 6; m++) {
			selectWindow(capillary_title);
			run("Duplicate...", "title=CAPILLARY_copy");
			roiManager("Select", m+3);
			run("32-bit");
			run("Make Inverse");
			run("Set...", "value=NaN");
			run("Select None");
			histogram_title = getTitle();
			Histogram(histogram_title, 3, 0, 120);
			selectWindow("Results");
			saveAs("Results", results_location+start_image_title + " - histogram list_capillary area " + m + ".csv");
			close("Results");
			run("Histogram", "bins=" + 3 + " x_min=" + 0 + " x_max=" + 120 + " y_max=Auto");
			saveAs("Tiff", results_location+start_image_title+ " - histogram_capillary area " + m);
			close(start_image_title+ " - histogram_capillary area " + m + ".tif");
			close("CAPILLARY_copy");
			// Results table
			Results("Capillary", m);
			counter++;
		}
		
		selectWindow(capillary_title);
		roiManager("Select", 9);
		run("32-bit");
		run("Make Inverse");
		run("Set...", "value=NaN");
		run("Select None");
		histogram_title = getTitle();
		Histogram(capillary_title, 3, 0, 120);
		selectWindow("Results");
		saveAs("Results", results_location+start_image_title + " - histogram list_whole capillary area.csv");
		close("Results");
		run("Histogram", "bins=" + 3 + " x_min=" + 0 + " x_max=" + 120 + " y_max=Auto");
		saveAs("Tiff", results_location+start_image_title+ " - histogram_whole capillary area");
		close(start_image_title+ " - histogram_whole capillary area");
		Results("Capillary", "ALL");
		counter++;
		HeatMap(capillary_title);
		saveAs("Tiff", results_location+start_image_title+ " - heat map_whole capillary area");
		
		Close();
		close("ROI Manager");
	}
}
IJ.renameResults("All measurements","Results");
saveAs("Results", image_location + "Results.csv");
close("Results");
close("Threshold");

// --------------------------------------
// FUNCTIONS
// --------------------------------------

function ScaleSetting(start_image_title, species, analysisType, resolution) {
	run("Set Scale...", "distance=1 known=1 unit=pixel");
	run("Set Measurements...", "centroid redirect=None decimal=3");
	run("Clear Results");
	
	setTool("oval");
	selectWindow(start_image_title);
	waitForUser("Please make Oval on OPTIC DISK and press OK to continue");
	getSelectionBounds(x, y, width, height);
	width_od = width;
	height_od = height;
	run("Measure");
	run("Select None");
	x2 = getResult("X", 0);
	y2 = getResult("Y", 0);
	
	if (species == "Human" && analysisType == "Whole retina") {
		getDimensions(width, height, channels, slices, frames);
		x_id = width/2;
		y_id = height/2;

		makeOval(x_id - (500 / resolution) / 2, y_id - (500 / resolution) / 2, 500 / resolution, 500 / resolution);
		selectWindow(start_image_title);
		waitForUser("Please transfer Oval on MACULA and press OK to continue");
		run("Measure");
		run("Select None");
		x1 = getResult("X", 1);
		y1 = getResult("Y", 1);

		// Angle
		makeLine(x1, y1, x2, y2);
		run("Measure");
		angle = getResult("Angle", 2);
		run("Select None");
		close("Results");
		// Coefficients
		k_h = (y2-y1)/(x2-x1);
		k_v = -1/k_h;
		// X AXIS POINTS
		x3 = 0;
		y3 = (k_h*(x3-x1))+y1;
		x4 = x_id*2;
		y4 = (k_h*(x4-x1))+y1;
		// Y AXIS POINTS - macula
		y5 = 0;
		x5 = x1+((y5-y1)/k_v);
		y6 = y_id*2;
		x6 = x1+((y6-y1)/k_v);
		//  Y AXIS POINTS - papilla
		y7 = 0;
		x7 = x2+((y7-y2)/k_v);
		y8 = y_id*2;
		x8 = x2+((y8-y2)/k_v);
	}
	
	od = (width_od+height_od)/2;
	run("Set Scale...", "distance=" + od + " known=1 unit=od global");
}

function ROI() {
	open(fullpath_image);
	rename("ROI");
	run("Set Scale...", "distance=1 known=1 unit=pixel");
	// PAPILLA
	run("Select All");
	setBackgroundColor(0, 0, 0);
	run("Clear", "slice");
	run("Invert");
	run("Select None");
	
	setColor("black");
	setLineWidth(2);
	drawLine(x3, y3, x4, y4);
	
	drawLine(x7, y7, x8, y8);
	makeOval(x2-(width_od/2), y2-(height_od/2), width_od, height_od);
	run("Clear", "slice");
	makeOval(x2-(width_oval/2), y2-(height_oval/2), width_oval, height_oval);
	run("Rotate...", "  angle=" + angle*-1);
	
	run("Clear Outside");
	run("Select None");
	run("Analyze Particles...", "add");
	
	// MACULA
	run("Select All");
	setBackgroundColor(0, 0, 0);
	run("Clear", "slice");
	run("Invert");
	run("Select None");
	
	setColor("black");
	setLineWidth(2);
	drawLine(x3, y3, x4, y4);

	drawLine(x5, y5, x6, y6);
	makeOval(x1 - (5500 / resolution) / 2, y1 - (5500 / resolution) / 2, 5500 / resolution, 5500 / resolution);
	run("Clear", "slice");
	run("Invert");
	drawOval(x1 - (5500 / resolution) / 2, y1 - (5500 / resolution) / 2, 5500 / resolution, 5500 / resolution);
	makeOval(x1-(width_oval/2), y1-(height_oval/2), width_oval, height_oval);
	run("Rotate...", "  angle=" + angle*-1);
	
	run("Clear Outside");
	run("Select None");
	run("Analyze Particles...", "add");
	
	// OVAL
	run("Select All");
	setBackgroundColor(0, 0, 0);
	run("Clear", "slice");
	run("Invert");
	run("Select None");
	
	makeOval(x2-(width_oval/2), y2-(height_oval/2), width_oval, height_oval);
	run("Rotate...", "  angle=" + angle*-1);
	roiManager("Add");
	run("Select None");
	close("ROI");
}

function ImageSegmentation(analysisType, start_image_title, classifier_location, classifier_name) {
	run("8-bit");
	if (species == "Mouse" || analysisType == "Single vessel") {
		setBackgroundColor(0, 0, 0);
		run("Clear Outside");
		run("Select None");
		if (species == "Mouse") {
			run("Enhance Local Contrast (CLAHE)", "blocksize=50 histogram=256 maximum=3 mask=*None* fast_(less_accurate)");
		}
	}
	
	run("Trainable Weka Segmentation");
	wait(2000);
	TWS=getTitle();
	selectWindow(TWS);
	call("trainableSegmentation.Weka_Segmentation.loadClassifier", classifier_location + classifier_name);
	call("trainableSegmentation.Weka_Segmentation.getProbability");
	prob_map = getTitle();
	
	setSlice(1);
	run("Duplicate...", "title=START");
	close(TWS);
	close(prob_map);
}
	
function OriginImage(analysisType, analysisVessel, start_image_title, min_thr, max_thr, min_area, max_area) {
	setOption("BlackBackground", true);
	setThreshold(min_thr, max_thr);
	run("Convert to Mask");
	if (species == "Mouse" || analysisType == "Single vessel") {
		if (analysisVessel == "AV") {
			run("Close-");
		}
		run("Fill Holes");
	}
	
	run("Set Measurements...", "area mean median redirect="+start_image_title+" decimal=3");
	run("Clear Results");
	run("Analyze Particles...", "size=" + min_area + "-" + max_area + " show=Masks summarize");
	
	IJ.renameResults("Summary","Results");
	count = getResult("Count", 0);
	area = getResult("Total Area", 0);
	mean_intensity = getResult("Mean", 0);
	median_intensity = getResult("Median", 0);
	close("Results");
	
	setAutoThreshold("Default");
	setThreshold(1, 255);
	run("Convert to Mask");
	close("MASK");
}

function Skeleton(title_origin_image) {
	selectWindow(title_origin_image);
	run("Duplicate...", "title=SKELETON");
	run("Skeletonize (2D/3D)");
	run("Clear Results");
	run("Summarize Skeleton");
	
	IJ.renameResults("Skeleton Stats","Results");
	End_points = getResult("# End-points", 0);
	Trees = getResult("# End-points", 0);
	skeleton_length = getResult("Total length", 0);
	skeleton_branching = getResult("# Branches", 0);
	close("Results");
}

function Tortuosity(analysisType, title_origin_image) { 
	// Removal of excess Skeleton Trees
	selectWindow("SKELETON");
	if (Trees > 1) {
		run("Set Measurements...", "area redirect=None decimal=3");
		run("Clear Results");
		run("Analyze Particles...", "  show=Nothing display");
		maxVal = 0;
		for (max = 0; max < nResults; max++) {
			val = getResult("Area", max);
			if (val > maxVal) {
				maxVal = val;
			}
		}
		run("Analyze Particles...", "size=" + (maxVal-0.01) + "-Infinity show=Masks");
		setAutoThreshold("Default");
		setThreshold(1, 255);
		setOption("BlackBackground", true);
		run("Convert to Mask");
	}

	// Length analysis
	run("Clear Results");
	run("Analyze Skeleton (2D/3D)", "prune=none calculate");
	selectImage("Longest shortest paths");
	skeleton_length_single = getResult("Longest Shortest Path", 0);
	close("Tagged skeleton");
	close("Results");
			
	// Straight line analysis
	selectWindow("Longest shortest paths");
	setAutoThreshold("Default dark");
	setThreshold(95, 97);
	setOption("BlackBackground", true);
	run("Convert to Mask");
	run("Options...", "iterations=5 count=1 black do=Dilate");
	run("Skeletonize (2D/3D)");
	run("Analyze Skeleton (2D/3D)", "prune=none");
	selectWindow("Tagged skeleton");
	setAutoThreshold("Default dark");
	setThreshold(29, 31);
	setOption("BlackBackground", true);
	run("Convert to Mask");
	run("Set Measurements...", "centroid redirect=None decimal=3");
	run("Clear Results");
	run("Analyze Particles...", "display");
	a = getResult("X", 0);
	b = getResult("Y", 0);
	c = getResult("X", 1);
	d = getResult("Y", 1);
	line_length = sqrt(pow(c - a, 2) + pow(d - b, 2));
	close("Results");
	close("Tagged skeleton");
	close("Mask of SKELETON");
	
	// Preparation for Diameter
	selectWindow("Longest shortest paths");
	Diameter(analysisType, title_origin_image);
}

function Diameter(analysisType, title_origin_image) { 
	// Diameter analysis
	selectWindow(title_origin_image);
	run("Local Thickness (masked, calibrated, silent)");
	W1 = getTitle();
	
	if (species == "Mouse" || analysisType == "Single vessel") {
		selectWindow("Longest shortest paths");
	}
	else {
		selectWindow("SKELETON");
	}
	run("32-bit");
	setAutoThreshold("Default dark");
	setThreshold(1.00, 1e30);
	run("NaN Background");
	run("Subtract...", "value=255 stack");
	W2 = getTitle();
	
	imageCalculator("Add create stack", W2, W1);
	histogram_title = getTitle();
	close(W1);
	close(W2);
}

function Histogram(histogram_title, Bin_number, X_min, X_max) {
	selectWindow(histogram_title);
	run("Clear Results");
	run("Set Measurements...", "mean median redirect=None decimal=3");
	run("Measure");
	mean_diameter = getResult("Mean", 0);
	median_diameter = getResult("Median", 0);
	close("Results");
	run("Clear Results");
	row = 0;
	for (b=0; b<Bin_number; b++) {
		getHistogram(values, counts, Bin_number, X_min, X_max);
	    setResult("Value", row, values[b]);
    	setResult("Count", row, counts[b]);
		row++;
	}
	updateResults();
}

function HeatMap(capillary_title) {
	names = newArray("D1", "D2", "D3");
    thresholds = newArray("1-40", "41-80", "81-120");
    colors = newArray("Blue", "Magenta", "Red");
    
    for (hm = 0; hm < names.length; hm++) {
        selectWindow(capillary_title);
        run("Duplicate...", "title=" + names[hm]);
        setAutoThreshold("Default dark");
        parts = split(thresholds[hm], "-");
        low = parseInt(trim(parts[0]));
        high = parseInt(trim(parts[1]));
        setThreshold(low, high);
        run("Convert to Mask");
        run(colors[hm]);
        run("RGB Color");
    }
	run("Merge Channels...", "c1=D3 c3=D1 c6=D2 create");
	roiManager("Select", 9);
	run("Clear Outside");
	run("Select None");
}

function Results(vessel, n) { 
	if (counter > 0) {
		IJ.renameResults("All measurements","Results");
	}
	setResult("Image", counter, start_image_title);
	setResult("Vessel", counter, vessel);
	if (species == "Mouse" || analysisType == "Single vessel") {
		setResult("Analysis number", counter, n);
	}
	if (analysisType == "Whole retina") {
    	setResult("Quadrant", counter, n);
	}
	setResult("Optic disc / pix", counter, od);
	if (choice == 1) {
		setResult("FAG area", counter, FAG_area);
		setResult("ROI area", counter, ROI_area);
		setResult("Ratio ROI/FAG", counter, ROI_area/FAG_area);
	}
	setResult("Area", counter, area);
	if (analysisType == "Whole retina") {
		if (vessel == "Arterioles and Venules") {
			setResult("Length", counter, skeleton_length);
			setResult("Branches", counter, skeleton_branching);
			setResult("Mean Diameter", counter, mean_diameter);
			setResult("Median Diameter", counter, median_diameter);
		}
		if (vessel == "Microaneurysms") {
			setResult("Count", counter, count);
		}
		if (vessel == "Capillary") {
			setResult("Mean Intensity", counter, mean_diameter);
			setResult("Median Intensity", counter, median_diameter);
		}
	}
	if (species == "Mouse" || analysisType == "Single vessel") {
		if (vessel == "Arteriole" || vessel == "Venule") {
			setResult("Skeleton Line", counter, skeleton_length_single);
			setResult("Straight Line", counter, line_length);
			setResult("Tortuosity", counter, skeleton_length_single/line_length);
			setResult("Mean Diameter", counter, mean_diameter);
			setResult("Median Diameter", counter, median_diameter);
		}	
		if (species == "Mouse" || vessel == "Capillary") {
			setResult("Mean Intensity", counter, mean_intensity);
			setResult("Median Intensity", counter, median_intensity);
			setResult("Length", counter, skeleton_length);
			setResult("Branches", counter, skeleton_branching);
		}	
	}
	updateResults();
	IJ.renameResults("Results","All measurements");
}

function Close() {
	close("*");
	close("Log");
}
