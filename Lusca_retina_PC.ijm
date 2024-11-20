///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//
//   Lusca - modificated algorithm for quantification of FAG analysis
//
//   Author: Iva Simunic
//   Contact - e-mail: iva.simunic25@gmail.com
//
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

//array list
setOption("ExpandableArrays", true);
array_classifier_name = newArray;
array_classifier_location = newArray;
array_image_data = newArray;

//lokacija slika
waitForUser("Choose the folder where the images are placed");
image_location = getDirectory("Choose the folder where the images are placed");
list_images = getFileList(image_location);

//tutorial option
tutorial = getBoolean("Do You have needed data for the image analysis?");

if (tutorial == 0) {
	fullpath_image = image_location + list_images[0];
	open(fullpath_image);
	start_image_title = getTitle();

	//setting scale
	setTool("line");
	waitForUser("Please draw the measure unite and press OK");
	run("Set Scale...", "known=1 unit=unit global");
	run("Select None");

	for (i = 1; i <= 2; i+=1) {
		//selecting ROI on the image
		selectWindow(start_image_title);
		run("Duplicate...", "use");
		setTool("freehand");
		waitForUser("Please select the ROI \nPlease first select ROI for arteries and veins and after that select ROI for capillaries");
		setBackgroundColor(0, 0, 0);
		run("Clear Outside");
		run("Select None");
		run("8-bit");
		run("Enhance Local Contrast (CLAHE)", "blocksize=50 histogram=256 maximum=3 mask=*None* fast_(less_accurate)");
	
		//Trainable Weka Segmentation - classifier formation and saving
		waitForUser("Trainable Weka Segmentation will be opened, please make and save your classifier \nPlease adjust input parameters in settings");		
	
		run("Trainable Weka Segmentation");
		wait(2000);
		TWS=getTitle();
		selectWindow(""+TWS+"");
		call("trainableSegmentation.Weka_Segmentation.changeClassName", "0", "angio");
		call("trainableSegmentation.Weka_Segmentation.changeClassName", "1", "background");

		waitForUser("When you have finished making and saving your classifier press OK");

		//classifier name
		Dialog.create("Classifier");
		Dialog.addString("Classifier name:", "");
		Dialog.show();
		array_classifier_name[i] = Dialog.getString();

		//classifier location
		waitForUser("Choose the folder where classifier is placed");
		array_classifier_location[i] = getDirectory("Choose the folder where classifier is placed");

		//Probability maps - information
		call("trainableSegmentation.Weka_Segmentation.getProbability");
		
		//threshold setting
		selectWindow("Probability maps");
		setSlice(1);
		run("Duplicate...", "use");
		image = getTitle();
		
		setAutoThreshold("Default dark");
		run("Threshold...");
		waitForUser("Press OK when you found the right threshold");
		Dialog.create("Threshold");
		Dialog.addNumber("Minimun value You chose for threshold:", "");
		Dialog.addNumber("Maximum value You chose for threshold:", "");
		Dialog.show();
		array_image_data[10+i] = Dialog.getNumber();
		array_image_data[20+i] = Dialog.getNumber();

		//min and max object setting
		selectWindow(image);
		setOption("BlackBackground", true);
		setThreshold(Min_threshold, Max_threshold);
		run("Convert to Mask");
		image = getTitle();
		particle_set = getBoolean("Do you have min and max particle dimension?");

		while (particle_set == 0) {
			selectWindow(image);
			run("Duplicate...", "use");
			Dialog.create("Area");
			Dialog.addNumber("Minimun area value You chose for particle recognition:", "");
			Dialog.addNumber("Maximum area value You chose for particle recognition:", "");
			Dialog.show();
			Min = Dialog.getNumber();
			Max = Dialog.getNumber();
			run("Analyze Particles...", "size=Min-Max show=Masks");
			waitForUser("Please check the masked image for the result and press 'OK' when done");
			particle_set = getBoolean("Do you have min and max particle dimension?");
		}

		Dialog.create("Area");
		Dialog.addNumber("Minimun area value You chose for particle recognition:", "");
		Dialog.addNumber("Maximum area value You chose for particle recognition:", "");
		Dialog.show();
		array_image_data[30+i] = Dialog.getNumber();
		array_image_data[40+i] = Dialog.getNumber();	
		
	
		if (i == 1) {
			//width paramerers setting
			selectWindow("Probability maps");
			setSlice(1);
			run("Duplicate...", "use");
			setOption("BlackBackground", true);
			setThreshold(array_image_data[11], array_image_data[21]);
			run("Convert to Mask");
			run("Close-");
			run("Analyze Particles...", "size=array_image_data[31]-array_image_data[41] show=Masks");	
			image = getTitle();				
	
			selectWindow(image);	
			run("Duplicate...", "title=W1 duplicate");
			selectWindow(image);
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
			selectWindow("Result of W2");
			image = getTitle();
		
			width_set = getBoolean("Do you have needed data (number of bins, minimum and maximum number for histogram) for width calculation?");
	
			while (width_set == 0) {
				selectWindow(image);
				run("Duplicate...", "use");
				Dialog.create("Width");
				Dialog.addNumber("Number of bins:", "");
				Dialog.addNumber("Minimum histogram number:", "");
				Dialog.addNumber("Maximum histogram number:", "");
				Dialog.show();								
				nBins = Dialog.getNumber();
				histMin = Dialog.getNumber();
				histMax = Dialog.getNumber();
				
				run("Clear Results");
				row = 0;
				getDimensions(width, height, channels, slices, frames);
				n = slices;
				for (m=0; m<nBins; m++) {
					sum = 0;
					for (k = 1; k <= n; k++) {
						setSlice(k);
						getHistogram(values, counts, nBins, histMin, histMax);
						sum += counts[m];
					}
			    	setResult("Value", row, values[m]);
		    		setResult("Count", row, sum);
					row++;
				}
				updateResults();
				run("Histogram", "bins=nBins x_min=histMin x_max=histMax y_max=Auto");
				waitForUser("Please check histogram and result table and press 'OK'");
				width_set = getBoolean("Do you have needed data (number of bins, minimum and maximum number for histogram) for width calculation?");
			}
			
			Dialog.create("Width");
			Dialog.addNumber("Number of bins:", "");
			Dialog.addNumber("Minimum histogram number:", "");
			Dialog.addNumber("Maximum histogram number:", "");
			Dialog.show();
			Bin_number = Dialog.getNumber();
			X_min = Dialog.getNumber();
			X_max = Dialog.getNumber();
		}
		close("*");
		open(fullpath_image);
		start_image_title = getTitle();
	}
close("Threshold");
close("Log");
close("*");
}


else {	
	//classifier name
	Dialog.create("Classifier");
	Dialog.addString("Classifier name for arteries and veins:", "classifier_a&v_exp4_1.model");
	Dialog.addString("Classifier name for capillaries:", "classifier_c_exp2_3.model");
	Dialog.show();
	array_classifier_name[1] = Dialog.getString();
	array_classifier_name[2] = Dialog.getString();

	//classifier location
	waitForUser("Choose the folder where classifiers are placed");
	array_classifier_location[1] = getDirectory("Choose the folder where classifier is placed");
	array_classifier_location[2] = getDirectory("Choose the folder where classifier is placed");

	//threshold,area and histogram setting
	Dialog.create("Threshold and area");
	Dialog.addNumber("Minimun value You chose for threshold - arteries and veins:", "0.45");
	Dialog.addNumber("Maximum value You chose for threshold - arteries and veins:", "1");
	Dialog.addNumber("Minimun area value You chose for particle recognition - arteries and veins:", "1");
	Dialog.addNumber("Maximum area value You chose for particle recognition - arteries and veins:", "99999");
	Dialog.addNumber("Minimun value You chose for threshold - capillaries:", "0.2");
	Dialog.addNumber("Maximum value You chose for threshold - capillaries:", "1");
	Dialog.addNumber("Minimun area value You chose for particle recognition - capillaries:", "0");
	Dialog.addNumber("Maximum area value You chose for particle recognition - capillaries:", "99999");
	Dialog.addNumber("Bin number for width histogram:", "3");
	Dialog.addNumber("Minimum X value for width histogram:", "0");
	Dialog.addNumber("Maximum X value for width histogram:", "0.6");
	Dialog.show();	
	array_image_data[11] = Dialog.getNumber();
	array_image_data[21] = Dialog.getNumber();
	array_image_data[31] = Dialog.getNumber();
	array_image_data[41] = Dialog.getNumber();		
	array_image_data[12] = Dialog.getNumber();
	array_image_data[22] = Dialog.getNumber();
	array_image_data[32] = Dialog.getNumber();
	array_image_data[42] = Dialog.getNumber();
	Bin_number = Dialog.getNumber();
	X_min = Dialog.getNumber();
	X_max = Dialog.getNumber();
}


//formation of the "Results" folder
results_location_arteries = image_location + "/Results - arteries/";
File.makeDirectory(results_location_arteries);
results_location_veins = image_location + "/Results - veins/";
File.makeDirectory(results_location_veins);
results_location_capillaries = image_location + "/Results - capillaries/";
File.makeDirectory(results_location_capillaries);


///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
counter = 0;

//for loop for automatic image analysis
for (i = 1; i <= list_images.length; i+=1) {
	//opening image
	fullpath_image = image_location + list_images[i-1];
	open(fullpath_image);
	start_image_title = getTitle();
	
	//setting scale
	run("Properties...", "channels=1 slices=1 frames=1 pixel_width=1.0000 pixel_height=1.0000 voxel_depth=1.0000");
	setTool("line");
	waitForUser("Please draw the measure unite");
	run("Set Measurements...", "  redirect=None decimal=3");
	run("Measure");
	selectWindow("Results");
	od = getResult("Length", 0);
	run("Set Scale...", "known=1 unit=unit global");
	run("Select None");
	close("*");
	close("Results");

	ROI_selection_makro_a = getBoolean("Would you like to do quantifications for arteries?");
	n1 = 1;
	
	while (ROI_selection_makro_a == 1) {
		open(fullpath_image);
		title = getTitle();
		
		//selecting ROI on the image
		selectWindow(title);
		setTool("polygon");
		waitForUser("Please select the ROI");
		setBackgroundColor(0, 0, 0);
		run("Clear Outside");
		run("Select None");
		run("8-bit");
		saveAs("Tiff", results_location_arteries+start_image_title+ " - analysis " + (n1+1) + " - crop");
		run("Enhance Local Contrast (CLAHE)", "blocksize=50 histogram=256 maximum=3 mask=*None* fast_(less_accurate)");
	
		//Lusca pipeline
		run("Trainable Weka Segmentation");
		wait(2000);
		TWS=getTitle();

		selectWindow(""+TWS+"");
		call("trainableSegmentation.Weka_Segmentation.loadClassifier", array_classifier_location[1] + array_classifier_name[1]);
		call("trainableSegmentation.Weka_Segmentation.getProbability");
		saveAs("Tiff", results_location_arteries+start_image_title+ " - analysis " + (n1+1) + " - probability maps");
		prob_maps_title = getTitle();

		//ANGIO MAKRO
		//origin image
		
		selectWindow(prob_maps_title);
		setSlice(1);
		run("Duplicate...", "use");
		setOption("BlackBackground", true);
		setThreshold(array_image_data[11], array_image_data[21]);
		run("Convert to Mask");
		run("Close-");
		run("Fill Holes");
		Min = array_image_data[31];
		Max = array_image_data[41];
		run("Set Measurements...", "bounding redirect=None decimal=3");
		run("Analyze Particles...", "size=Min-Max show=Masks");
		saveAs("Tiff", results_location_arteries+start_image_title+ " - analysis " + (n1+1) + " - origin image");
		title_angio_makro = getTitle();		
	
		//tortuosity
		selectWindow(title_angio_makro);
		run("Duplicate...", "use");
		run("Skeletonize (2D/3D)");
		skeleton_title = getTitle();
		run("Summarize Skeleton");
		IJ.renameResults("Skeleton Stats","Results");
		End_points = getResult("# End-points", 0);
		close("Results");
		
		if (End_points<2) {
			run("Options...", "iterations=3 count=1 black do=Dilate");
			run("Skeletonize (2D/3D)");
			run("Summarize Skeleton");
			IJ.renameResults("Skeleton Stats","Results");
			End_points = getResult("# End-points", 0);
		}
		
		if (End_points>2) {
			while (End_points>2) {
				run("Analyze Skeleton (2D/3D)", "prune=none");
				close("Results");
				close("Branches");
				setAutoThreshold("Default no-reset");
				run("Threshold...");
				setThreshold(126, 128);
				setOption("BlackBackground", true);
				run("Convert to Mask");
				run("Analyze Particles...", "add");
				branches = getTitle();
				ROI_size = RoiManager.size;
				Max_Length = 0;
				Max_ROI = 0;
				Max_End_points = 0;
			
				for (roi = 0; roi < ROI_size; roi++) {
					selectWindow(branches);
					run("Duplicate...", "title=X");
					roiManager("Select", roi);
					run("Clear", "slice");run("Threshold...");
					setThreshold(1, 255);
					setOption("BlackBackground", true);
					run("Convert to Mask");
					run("Options...", "iterations=5 count=1 black do=Dilate");
					run("Skeletonize (2D/3D)");
					run("Summarize Skeleton");
					IJ.renameResults("Skeleton Stats","Results");
					End_points = getResult("# End-points", 0);
					Length = getResult("Total length", 0);
					close("Results");
					close("X");
					if (Length>Max_Length) {
						Max_Length = Length;
						Max_ROI = roi;
						Max_End_points = End_points;
					}
				}
			
				selectWindow(branches);
				run("Duplicate...", "title=Branches");
				close("Tagged skeleton");
				roiManager("Select", Max_ROI);
				run("Clear", "slice");
				run("Threshold...");
				setThreshold(1, 255);
				setOption("BlackBackground", true);
				run("Convert to Mask");
				run("Options...", "iterations=5 count=1 black do=Dilate");
				run("Skeletonize (2D/3D)");
				End_points = Max_End_points;
				close("ROI manager");
			}
		}
		
		if (End_points == 2) {
			skeleton = getTitle();
			run("Analyze Skeleton (2D/3D)", "prune=none");
			skeleton_length_a = getResult("Maximum Branch Length", 0);
			close("Results");
			setAutoThreshold("Default dark");
			run("Threshold...");
			setThreshold(29, 31);
			setOption("BlackBackground", true);
			run("Convert to Mask");
			run("Analyze Particles...", "add");
			close("Tagged skeleton");
		
			roiManager("Select", 0);
			Roi.getCoordinates(xpoints, ypoints);
			x1 = xpoints[0];
			y1 = ypoints[0];

			roiManager("Select", 1);
			Roi.getCoordinates(xpoints, ypoints);
			x2 = xpoints[1];
			y2 = ypoints[1];
	
			makeLine(x1, y1, x2, y2);
			run("Set Measurements...", "  redirect=None decimal=3");
			run("Measure");
			selectWindow("Results");
			line_length_a = getResult("Length", 0);
			close("Results");
			run("Select None");
			
			//width
			selectWindow(title_angio_makro);
			run("Duplicate...", "title=W1 duplicate");
			selectWindow(skeleton);
			run("Duplicate...", "title=W2 duplicate");

			selectWindow("W1");
			run("Local Thickness (masked, calibrated, silent)");
			saveAs("Tiff", results_location_arteries+start_image_title+ " - analysis " + (n1+1) + " - Local Thickness");
			W1 = getTitle();
			selectWindow("W2");
			run("32-bit");
			setAutoThreshold("Default dark");
			setThreshold(1.00, 1e30);
			run("NaN Background", "stack");
			run("Subtract...", "value=255 stack");
			W2 = getTitle();
			imageCalculator("Add create stack", W2, W1);
			W1 = "W1";
			W2 = "W2";
			
			selectWindow("Result of W2");
			saveAs("Tiff", results_location_arteries+start_image_title+ " - analysis " + (n1+1) + " - skeletons of Local Thickness");
		
			//mean and median from skeletons of Local Thickness
			run("Set Measurements...", "mean median redirect=None decimal=3");
			run("Measure");
			mean_a = getResult("Mean", 0);
			median_a = getResult("Median", 0);
			close("Results");

			//list from histogram
			nBins = Bin_number;
			histMin = X_min;
			histMax = X_max;
			run("Clear Results");
			row = 0;
			getDimensions(width, height, channels, slices, frames);
			n = slices;
			for (m=0; m<nBins; m++) {
				sum = 0;
				for (k = 1; k <= n; k++) {
					setSlice(k);
					getHistogram(values, counts, nBins, histMin, histMax);
					sum += counts[m];
				}
			    setResult("Value", row, values[m]);
    			setResult("Count", row, sum);
				row++;
			}
		
			updateResults();
			selectWindow("Results");
			saveAs("Results", results_location_arteries+start_image_title + " - analysis " + (n1+1) + " - histrogram list.csv");
			close("Results");

			run("Histogram", "bins=nBins x_min=histMin x_max=histMax y_max=Auto");
			saveAs("Tiff", results_location_arteries+start_image_title+ " - analysis " + (n1+1) + " - histogram");	
		
			close("*");
			ROI_selection_makro_a = getBoolean("Would you like to do more quantifications for arteries?");				
	
			close("ROI Manager");
			close("Log");
			close("Threshold");
		
			//formation of results table
			if (counter == 0) {
				setResult("Image", counter, start_image_title);
				setResult("Vessel", counter, "Artery");
				setResult("Analysis number", counter, n1);
				setResult("Opticki disk", counter, od);
				setResult("Skeleton Line", counter, skeleton_length_a);
				setResult("Straight line", counter, line_length_a);
				setResult("Tortuosity", counter, skeleton_length_a/line_length_a);
				setResult("Mean", counter, mean_a);
				setResult("Median", counter, median_a);
				updateResults();
				IJ.renameResults("Results","All measurements");
			}
			else {
				IJ.renameResults("All measurements","Results");
				setResult("Image", counter, start_image_title);
				setResult("Vessel", counter, "Artery");
				setResult("Analysis number", counter, n1);
				setResult("Opticki disk", counter, od);
				setResult("Skeleton Line", counter, skeleton_length_a);
				setResult("Straight line", counter, line_length_a);
				setResult("Tortuosity", counter, skeleton_length_a/line_length_a);
				setResult("Mean", counter, mean_a);
				setResult("Median", counter, median_a);
				updateResults();
				IJ.renameResults("Results","All measurements");
			}
			counter++;
			n1++;
		}
		
		else {
			waitForUser("Please make the selecetion again. \nExact endpoints could not be found.");
			close("*");
			ROI_selection_makro_a = 1;				
	
			close("ROI Manager");
			close("Log");
			close("Threshold");
		}
	}

	close("*");
	
	ROI_selection_makro_v = getBoolean("Would you like to do quantifications for veins?");
	n2 = 1;
	
	while (ROI_selection_makro_v == 1) {
		open(fullpath_image);
		title = getTitle();
		
		//selecting ROI on the image
		selectWindow(title);
		setTool("polygon");
		waitForUser("Please select the ROI");
		setBackgroundColor(0, 0, 0);
		run("Clear Outside");
		run("Select None");
		run("8-bit");
		saveAs("Tiff", results_location_veins+start_image_title+ " - analysis " + (n2+1) + " - crop");
		run("Enhance Local Contrast (CLAHE)", "blocksize=50 histogram=256 maximum=3 mask=*None* fast_(less_accurate)");
	
		//Lusca pipeline
		run("Trainable Weka Segmentation");
		wait(2000);
		TWS=getTitle();

		selectWindow(""+TWS+"");
		call("trainableSegmentation.Weka_Segmentation.loadClassifier", array_classifier_location[1] + array_classifier_name[1]);
		call("trainableSegmentation.Weka_Segmentation.getProbability");
		saveAs("Tiff", results_location_veins+start_image_title+ " - analysis " + (n2+1) + " - probability maps");
		prob_maps_title = getTitle();

		//ANGIO MAKRO
		//origin image
		selectWindow(prob_maps_title);
		setSlice(1);
		run("Duplicate...", "use");
		setOption("BlackBackground", true);
		setThreshold(array_image_data[11], array_image_data[21]);
		run("Convert to Mask");
		run("Close-");
		run("Fill Holes");
		Min = array_image_data[31];
		Max = array_image_data[41];
		run("Set Measurements...", "bounding redirect=None decimal=3");
		run("Analyze Particles...", "size=Min-Max show=Masks");
		saveAs("Tiff", results_location_veins+start_image_title+ " - analysis " + (n2+1) + " - origin image");
		title_angio_makro = getTitle();		
	
		//tortuosity
		selectWindow(title_angio_makro);
		run("Duplicate...", "use");
		run("Skeletonize (2D/3D)");
		skeleton_title = getTitle();
		run("Summarize Skeleton");
		IJ.renameResults("Skeleton Stats","Results");
		End_points = getResult("# End-points", 0);
		close("Results");
		
		if (End_points<2) {
			run("Options...", "iterations=3 count=1 black do=Dilate");
			run("Skeletonize (2D/3D)");
			run("Summarize Skeleton");
			IJ.renameResults("Skeleton Stats","Results");
			End_points = getResult("# End-points", 0);
		}
		
		if (End_points>2) {
			while (End_points>2) {
				run("Analyze Skeleton (2D/3D)", "prune=none");
				close("Results");
				close("Branches");
				setAutoThreshold("Default no-reset");
				run("Threshold...");
				setThreshold(126, 128);
				setOption("BlackBackground", true);
				run("Convert to Mask");
				run("Analyze Particles...", "add");
				branches = getTitle();
				ROI_size = RoiManager.size;
				Max_Length = 0;
				Max_ROI = 0;
				Max_End_points = 0;
			
				for (roi = 0; roi < ROI_size; roi++) {
					selectWindow(branches);
					run("Duplicate...", "title=X");
					roiManager("Select", roi);
					run("Clear", "slice");run("Threshold...");
					setThreshold(1, 255);
					setOption("BlackBackground", true);
					run("Convert to Mask");
					run("Options...", "iterations=5 count=1 black do=Dilate");
					run("Skeletonize (2D/3D)");
					run("Summarize Skeleton");
					IJ.renameResults("Skeleton Stats","Results");
					End_points = getResult("# End-points", 0);
					Length = getResult("Total length", 0);
					close("Results");
					close("X");
					if (Length>Max_Length) {
						Max_Length = Length;
						Max_ROI = roi;
						Max_End_points = End_points;
					}
				}
				
				selectWindow(branches);
				run("Duplicate...", "title=Branches");
				close("Tagged skeleton");
				roiManager("Select", Max_ROI);
				run("Clear", "slice");
				run("Threshold...");
				setThreshold(1, 255);
				setOption("BlackBackground", true);
				run("Convert to Mask");
				run("Options...", "iterations=5 count=1 black do=Dilate");
				run("Skeletonize (2D/3D)");
				End_points = Max_End_points;
				close("ROI manager");
			}
		}
		
		if (End_points == 2) {
			skeleton = getTitle();
			run("Analyze Skeleton (2D/3D)", "prune=none");
			skeleton_length_v = getResult("Maximum Branch Length", 0);
			close("Results");
			setAutoThreshold("Default dark");
			run("Threshold...");
			setThreshold(29, 31);
			setOption("BlackBackground", true);
			run("Convert to Mask");
			run("Analyze Particles...", "add");
			close("Tagged skeleton");
		
			roiManager("Select", 0);
			Roi.getCoordinates(xpoints, ypoints);
			x1 = xpoints[0];
			y1 = ypoints[0];

			roiManager("Select", 1);
			Roi.getCoordinates(xpoints, ypoints);
			x2 = xpoints[1];
			y2 = ypoints[1];
	
			makeLine(x1, y1, x2, y2);
			run("Set Measurements...", "  redirect=None decimal=3");
			run("Measure");
			selectWindow("Results");
			line_length_v = getResult("Length", 0);
			close("Results");
			run("Select None");
			
			//width
			selectWindow(title_angio_makro);
			run("Duplicate...", "title=W1 duplicate");
			selectWindow(skeleton);
			run("Duplicate...", "title=W2 duplicate");

			selectWindow("W1");
			run("Local Thickness (masked, calibrated, silent)");
			saveAs("Tiff", results_location_veins+start_image_title+ " - analysis " + (n2+1) + " - Local Thickness");
			W1 = getTitle();
			selectWindow("W2");
			run("32-bit");
			setAutoThreshold("Default dark");
			setThreshold(1.00, 1e30);
			run("NaN Background", "stack");
			run("Subtract...", "value=255 stack");
			W2 = getTitle();
			imageCalculator("Add create stack", W2, W1);
			W1 = "W1";
			W2 = "W2";
			
			selectWindow("Result of W2");
			saveAs("Tiff", results_location_veins+start_image_title+ " - analysis " + (n2+1) + " - skeletons of Local Thickness");
		
			//mean and median from skeletons of Local Thickness
			run("Set Measurements...", "mean median redirect=None decimal=3");
			run("Measure");
			mean_v = getResult("Mean", 0);
			median_v = getResult("Median", 0);
			close("Results");

			//list from histogram
			nBins = Bin_number;
			histMin = X_min;
			histMax = X_max;
			run("Clear Results");
			row = 0;
			getDimensions(width, height, channels, slices, frames);
			n = slices;
			for (m=0; m<nBins; m++) {
				sum = 0;
				for (k = 1; k <= n; k++) {
					setSlice(k);
					getHistogram(values, counts, nBins, histMin, histMax);
					sum += counts[m];
				}
			    setResult("Value", row, values[m]);
    			setResult("Count", row, sum);
				row++;
			}
			
			updateResults();
			selectWindow("Results");
			saveAs("Results", results_location_veins+start_image_title + " - analysis " + (n2+1) + " - histrogram list.csv");
			close("Results");

			run("Histogram", "bins=nBins x_min=histMin x_max=histMax y_max=Auto");
			saveAs("Tiff", results_location_veins+start_image_title+ " - analysis " + (n2+1) + " - histogram");	
		
			close("*");
			ROI_selection_makro_v = getBoolean("Would you like to do more quantifications for veins?");				
		
			close("ROI Manager");
			close("Log");
			close("Threshold");
		
			//formation of results table
			if (counter == 0) {
				setResult("Image", counter, start_image_title);
				setResult("Vessel", counter, "Vein");
				setResult("Analysis number", counter, n2);
				setResult("Opticki disk", counter, od);
				setResult("Skeleton Line", counter, skeleton_length_v);
				setResult("Straight line", counter, line_length_v);
				setResult("Tortuosity", counter, skeleton_length_v/line_length_v);
				setResult("Mean", counter, mean_v);
				setResult("Median", counter, median_v);
				updateResults();
				IJ.renameResults("Results","All measurements");
			}
			else {
				IJ.renameResults("All measurements","Results");
				setResult("Image", counter, start_image_title);
				setResult("Vessel", counter, "Vein");
				setResult("Analysis number", counter, n2);
				setResult("Opticki disk", counter, od);
				setResult("Skeleton Line", counter, skeleton_length_v);
				setResult("Straight line", counter, line_length_v);
				setResult("Tortuosity", counter, skeleton_length_v/line_length_v);
				setResult("Mean", counter, mean_v);
				setResult("Median", counter, median_v);
				updateResults();
				IJ.renameResults("Results","All measurements");
			}
			counter++;
			n2++;
		}
		else {
			waitForUser("Please make the selecetion again. \nExact endpoints could not be found.");
			close("*");
			ROI_selection_makro_v = 1;				
	
			close("ROI Manager");
			close("Log");
			close("Threshold");
		}
	}

	close("*");
	
	ROI_selection_mikro = getBoolean("Would you like to do quantifications for capillaries?");
	n3 = 1;
	
	while (ROI_selection_mikro == 1) {
		open(fullpath_image);
		title = getTitle();
		
		//selecting ROI on the image
		choice = getBoolean("Please select one option", "Manual ROI", "Predetermined ROI");
		
		if (choice == 1) {
			selectWindow(title);
			setTool("oval");
			waitForUser("Please select the FAG ROI");
			run("Set Measurements...", "area redirect=None decimal=3");
			run("Measure");
			selectWindow("Results");
			FAG_area = getResult("Area", 0);
			close("Results");
			run("Select None");
			setTool("freehand");
			waitForUser("Please select the capillary ROI");
			run("Set Measurements...", "area redirect=None decimal=3");
			run("Measure");
			selectWindow("Results");
			ROI_area = getResult("Area", 0);
			close("Results");
		}
		
		else {
			selectWindow(title);
			makePolygon(50,50,25,180,75,180);
			waitForUser("Please put ROI in appropriate position");
		}

		
		setBackgroundColor(0, 0, 0);
		run("Clear Outside");
		run("Select None");
		run("8-bit");
		saveAs("Tiff", results_location_capillaries+start_image_title+ " - analysis " + (n3+1) + " - crop");
		run("Enhance Local Contrast (CLAHE)", "blocksize=50 histogram=256 maximum=3 mask=*None* fast_(less_accurate)");
	
		//Lusca pipeline
		run("Trainable Weka Segmentation");
		wait(2000);
		TWS=getTitle();

		selectWindow(""+TWS+"");
		call("trainableSegmentation.Weka_Segmentation.loadClassifier", array_classifier_location[2] + array_classifier_name[2]);
		call("trainableSegmentation.Weka_Segmentation.getProbability");
		saveAs("Tiff", results_location_capillaries+start_image_title+ " - analysis " + (n3+1) + " - probability maps");
		prob_maps_title = getTitle();
	
		//ANGIO MIKRO
		//origin image
		open(fullpath_image);
		start_image_title = getTitle();
		selectWindow(prob_maps_title);
		setSlice(1);
		run("Duplicate...", "use");
		setOption("BlackBackground", true);
		setThreshold(array_image_data[12], array_image_data[22]);
		run("Convert to Mask");
		Min = array_image_data[32];
		Max = array_image_data[42];
		run("Set Measurements...", "area mean redirect="+start_image_title+" decimal=3");
		run("Analyze Particles...", "size=Min-Max show=Masks summarize");
		saveAs("Tiff", results_location_capillaries+start_image_title+ " - analysis " + (n3+1) + " - origin image");
		title_angio_mikro = getTitle();
		
		//area, number and intensity
		IJ.renameResults("Summary","Results");
		count = getResult("Count", 0);
		area = getResult("Total Area", 0);
		intensity = getResult("Mean", 0);
		close("Results");
		
		//length and branching
		selectWindow(title_angio_mikro);
		run("Duplicate...", "use");
		run("Skeletonize (2D/3D)");
		saveAs("Tiff", results_location_capillaries+start_image_title+ " - analysis " + (n3+1) + " - skeletons");
		run("Summarize Skeleton");
		IJ.renameResults("Skeleton Stats","Results");
		skeleton_length_c = getResult("Total length", 0);
		skeletn_branching_c = getResult("# Branches", 0);
		close("Results");
	
		close("*");
		ROI_selection_mikro = getBoolean("Would you like to do quantifications for capillaries?");	
		
		close("ROI Manager");
		close("Log");
		close("Threshold");
		
		//formation of results table
		if (counter == 0) {
			if (choice == 1) {
				setResult("Image", counter, start_image_title);
				setResult("Vessel", counter, "Capillary");
				setResult("Analysis number", counter, n3);
				setResult("Opticki disk", counter, od);
				setResult("FAG area", counter, FAG_area);
				setResult("ROI area", counter, ROI_area);
				setResult("Ratio ROI/FAG", counter, ROI_area/FAG_area);
				setResult("Count", counter, count);
				setResult("Area", counter, area);
				setResult("Intensity", counter, intensity);
				setResult("Length", counter, skeleton_length_c);
				setResult("Branches", counter, skeletn_branching_c);
				updateResults();
				IJ.renameResults("Results","All measurements");
			}
			else {
				setResult("Image", counter, start_image_title);
				setResult("Vessel", counter, "Capillary");
				setResult("Analysis number", counter, n3);
				setResult("Opticki disk", counter, od);
				setResult("Count", counter, count);
				setResult("Area", counter, area);
				setResult("Intensity", counter, intensity);
				setResult("Length", counter, skeleton_length_c);
				setResult("Branches", counter, skeletn_branching_c);
				updateResults();
				IJ.renameResults("Results","All measurements");
			}
		}
		else {
			if (choice == 1) {
				IJ.renameResults("All measurements","Results");
				setResult("Image", counter, start_image_title);
				setResult("Vessel", counter, "Capillary");
				setResult("Analysis number", counter, n3);
				setResult("FAG area", counter, FAG_area);
				setResult("ROI area", counter, ROI_area);
				setResult("Ratio ROI/FAG", counter, ROI_area/FAG_area);
				setResult("Count", counter, count);
				setResult("Area", counter, area);
				setResult("Intensity", counter, intensity);
				setResult("Length", counter, skeleton_length_c);
				setResult("Branches", counter, skeletn_branching_c);
				updateResults();
				IJ.renameResults("Results","All measurements");
			}
			else {
				IJ.renameResults("All measurements","Results");
				setResult("Image", counter, start_image_title);
				setResult("Vessel", counter, "Capillary");
				setResult("Analysis number", counter, n3);
				setResult("Count", counter, count);
				setResult("Area", counter, area);
				setResult("Intensity", counter, intensity);
				setResult("Length", counter, skeleton_length_c);
				setResult("Branches", counter, skeletn_branching_c);
				updateResults();
				IJ.renameResults("Results","All measurements");
			}
		}
		counter++;
		n3++;
	}
	close("*");
}

IJ.renameResults("All measurements","Results");
saveAs("Results", image_location+ "Results");
close("Results");


///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////