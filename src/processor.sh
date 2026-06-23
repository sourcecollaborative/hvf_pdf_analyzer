#!/usr/local/bin/node
/////////////////////////////////////////////////////////////////////////////////
//
// processor.sh
//
// VISUAL FIELD PVALUE DATA EXTRACTION SCRIPT
//
// (C) 2017 BY EDWARD H. TRAGER AND THE REGENTS OF THE UNIVERSITY OF MICHIGAN.  
// ALL RIGHTS RESERVED.
//
//////////////////////////////////////////////////////////////////////////////////

// READ COMMAND LINE ARGUMENT(S):

if(process.argv.length<3){
	console.error("USAGE: " + process.argv[1] + " <filename>");
	return 1;
}

// FILE FROM COMMAND LINE:
var vf_filename=process.argv[2];

// PARSE FILE NAME:
var data=parseFileName(vf_filename);
//console.log("----------------------------------------------");
//console.log("STEM   :"+data.stem      );
//console.log("EXT    :"+data.ext       );
//console.log("DATE   :"+data.date      );
//console.log("OD_OS  :"+data.od_os     );
//console.log("machine:"+data.machine   );
//console.log("patient:"+data.patient_id);
//console.log("----------------------------------------------");

// SOME GLOBALS FOR COLORIZING STDERR STATEMENTS:
var COLOR_RED="\033[31m";
var COLOR_GRN="\033[32m";
var COLOR_BLU="\033[34m";
var NO_COLOR ="\033[0m";

// Use the JIMP library:
var Jimp = require("jimp");

// SIZE OF THE GRAPHIC REGIONS IN PIXELS:
var size = 18;

// DELIMITER FOR DATA OUTPUT:
var DLM = "\t" // TAB CHARACTER

// COLOR MASKS:
var green  = new Jimp(size,size,Jimp.rgbaToInt(0,255,0,128), function (err, image) {});
var blue   = new Jimp(size,size,Jimp.rgbaToInt(0,0,255,128), function (err, image) {});
var red    = new Jimp(size,size,Jimp.rgbaToInt(255,0,0,128), function (err, image) {});
var orange = new Jimp(size,size,Jimp.rgbaToInt(255,128,0,128), function (err, image) {});
var purple = new Jimp(size,size,Jimp.rgbaToInt(255,0,255,128), function (err, image) {});
var gray   = new Jimp(size,size,Jimp.rgbaToInt(64,64,64,128), function (err, image) {});

//////////////////////////////////
//
// REGION ONE START POSITION DERIVED USING INKSCAPE:
//
//////////////////////////////////
var xstt1 =  144;
var ystt1 = 1127;

//////////////////////////////////
//
// REGION TWO START POSITION DERIVED USING INKSCAPE:
//
//////////////////////////////////
var xstt2 =  527;
var ystt2 = ystt1;

//////////////////////////////////////////////////////////////////
//
// INTERVAL IN PIXELS (AVERAGED) BETWEEN BLOCK GRAPHIC ELEMENTS:
//
//////////////////////////////////////////////////////////////////
var interval =24.4;

///////////////////////////////////////////////////////////////////////////
//
// isWhite() : Returns TRUE if the value is whiter than the 50% gray point
//
///////////////////////////////////////////////////////////////////////////
function isWhite(imageData, x, y){
	var RED=0;
	var GRN=1;
	var BLU=2;
	var ALP=3;
	var index = (y*imageData.width + x)*4;
	var red   = imageData.data[index+RED];
	var grn   = imageData.data[index+GRN];
	var blu   = imageData.data[index+BLU];
	var alp   = imageData.data[index+ALP];
	var avg   = 0.25*(red+grn+blu+alp);
	// console.log("R"+red+"G"+grn+"B"+blu+"A"+alp+"X"+avg);
	// 
	// return TRUE if value is whiter than the 50% gray point:
	//
	return (avg>128);
}

//
// THESE ARE GLOBAL CONSTANTS USED BY CLASSIFY, ETC:
//
var NORMALOUT   = 0;
var NORMALIN    = 1;
var PROBVAL05   = 2;
var PROBVAL02   = 3;
var PROBVAL01   = 4;
var PROBVAL005  = 5;
var PROBVALERR  = 6;

///////////////////////////////////////////////////////////////////////////
//
// classify
//
///////////////////////////////////////////////////////////////////////////
function classify(imageData,x,y,sz){
	/////////////////////////////////////////////////////
	//
	// PHASE ONE: GATHER SOME DATA ON THE IMAGE REGION:
	//
	/////////////////////////////////////////////////////
	x = x | 0; // force x to integer
	y = y | 0; // force y to integer
	//console.log("in show() with x="+x+" y="+y+" sz="+sz+" ...");
	var whiteCount=0;
	var blackCount=0;
	var maxRunOfBlackCount=0;
	for(var yy=y;yy<y+sz;yy++){
		var row="";
		var runOfBlack=false;
		var runOfBlackCount=0;
		for(var xx=x;xx<x+sz;xx++){
			if(isWhite(imageData,xx,yy)){
				// DEBUG: row+="▒"; // a WHITE pixel
				whiteCount++;
				//
				// If we were on a runOfBlack pixels and now we 
				// have just transitioned back to a white pixel,
				// then increment the runOfBlackCount counter:
				//
				if(runOfBlack){
					runOfBlackCount++;
					runOfBlack=false;
				}
			}else{
				// DEBUG row+="█"; // a BLACK pixel
				blackCount++;
				if(!runOfBlack){
					runOfBlack=true;
				}
				//
				// If we are on the very last pixel of the row
				// and it is BLACK, then also increment runOfBlackCount:
				//
				if(xx==x+sz-1 && runOfBlack){
					runOfBlackCount++;
				}
			}
		}
		if(runOfBlackCount>maxRunOfBlackCount){
			maxRunOfBlackCount=runOfBlackCount;
		}
		// DEBUG: console.log(row);
	}
	/////////////////////////////////////////////////////
	//
	// PHASE TWO: CLASSIFY:
	//
	/////////////////////////////////////////////////////
	// DEBUG: console.log("W="+whiteCount+" B="+blackCount+" MROB="+maxRunOfBlackCount);
	// DEBUG: console.log("");
	if(blackCount==0){
		return NORMALOUT;
	}else if(blackCount>0 && blackCount<=4 && maxRunOfBlackCount==1){
		return NORMALIN;
	}else if(blackCount>=4 && blackCount<50 && maxRunOfBlackCount==2){
		return PROBVAL05;
	}else if(blackCount>50 && blackCount<100){
		return PROBVAL02;
	}else if(blackCount>100 && blackCount<200){
		return PROBVAL01;
	}else if(blackCount>200 && maxRunOfBlackCount==1){
		return PROBVAL005;
	}else{
		return PROBVALERR;
	}
}

///////////////////////////////////////////////////////////////////////////
//
// formatColumn
//
///////////////////////////////////////////////////////////////////////////
function formatColumn(clas){
	var r = DLM;
	switch(clas){
	case NORMALOUT:
		r += "OB";
		break;
	case NORMALIN:
		r += "N";
		break;
	case PROBVAL05:
		r += "0.05";
		break;
	case PROBVAL02:
		r += "0.02";
		break;
	case PROBVAL01:
		r += "0.01";
		break;
	case PROBVAL005:
		r += "0.005";
		break;
	case PROBVALERR:
		r += "ERR";
		break;
	}
	return r;
}


///////////////////////////////////////////////////////////////////////////
//
// processVisualField
//
///////////////////////////////////////////////////////////////////////////
function processVisualField(file_to_process,output_file){
	
	// SET UP THE START OF THE OUTPUT DATA STRING:
	var TDV = "TDV";
	var PDV = "PDV";
	// THE DATA STRING:
	var ds= data.patient_id + DLM + data.od_os + DLM + data.date + DLM + data.time + DLM + data.machine ;
	//
	// SET UP AN EMPTY DATA STRING TO USE AS A REPLACEMENT WHEN THERE IS A PROBLEM WITH THE GRAPH:
	//
	var empty80Columns ="";
	for(var i=0;i<80;i++){
		empty80Columns += formatColumn(NORMALOUT);
	}
	//
	// READ AND PROCESS THE FILE:
	//
	Jimp.read(file_to_process).then(function (vf) {
		//
		//console.log("Now processing " + file_to_process + "...");
		//
		
		// INITIALIZE THESE TO TRACK THE PROBLEM CASES (RARE, BUT THEY EXIST):
		var dss="";
		var outOfBoundsCount=0;
		var problemInTotalDeviation=0;
		var problemInPatternDeviation=0;
		
		//////////////////////////////////////////////////
		//
		// TOTAL DEVIATION SECTION:
		//
		//////////////////////////////////////////////////
		ds += DLM + TDV ;
		
		
		for(var j=0;j<8;j++){
			var y = ystt1 + j*interval;
			for(var i=0;i<10;i++){
				var x = xstt1 + i*interval;
				var clas = classify(vf.bitmap,x,y,size);
				colorize(vf,x,y,clas);
				dss += formatColumn(clas);
				
				if(clas===NORMALOUT){
					outOfBoundsCount++;
				}
			}
		}
		if(outOfBoundsCount>28){
			// There is a problem with the TOTAL DEVIATION graph,
			// So blank out all of the data:
			ds += empty80Columns;
			problemInTotalDeviation++;
		}else{
			// Get here if the graph is ok, so add the data columns:
			ds += dss;
		}
		
		//////////////////////////////////////////////////
		//
		// PATTERN DEVIATION SECTION: THIS LOOKS THE SAME AS ABOVE, BASICALLY:
		//
		//////////////////////////////////////////////////
		ds += DLM + PDV;
		
		// REINITIALIZE THESE:
		dss="";
		outOfBoundsCount=0;
		
		for(var j=0;j<8;j++){
			var y = ystt2 + j*interval;
			for(var i=0;i<10;i++){
				var x = xstt2 + i*interval;
				var clas = classify(vf.bitmap,x,y,size);
				colorize(vf,x,y,clas);
				dss += formatColumn(clas);
				
				if(clas===NORMALOUT){
					outOfBoundsCount++;
				}
			}
		}
		if(outOfBoundsCount>28){
			// There is a problem with the PATTERN DEVIATION graph,
			// So blank out all of the data:
			ds += empty80Columns;
			problemInPatternDeviation++;
		}else{
			// Get here if the graph is ok, so add the data columns:
			ds += dss;
		}
		
		// SAVE THE COLORIZED OUTPUT FILE:
		vf.write(output_file);
		
		// WRITE THESE MESSAGES TO STDERR, IF AT ALL:
		console.error(COLOR_BLU + "Input : " + file_to_process + " processed!" + NO_COLOR );
		console.error(COLOR_GRN + "Output: " + output_file     + " written!"   + NO_COLOR );
		if(problemInTotalDeviation){
			console.error(COLOR_RED + "WARNING: The TOTAL DEVIATION graph is missing or has irregularities." + NO_COLOR );
		}
		if(problemInPatternDeviation){
			console.error(COLOR_RED + "WARNING: The PATTERN DEVIATION graph is missing or has irregularities." + NO_COLOR );
		}
		//
		// WRITE THE DATA OUT TO STDOUT:
		//
		console.log(ds);
	}).catch(function (err) {
		console.error(err);
	});
}


/////////////////////////////////////////
//
// colorize:
//
/////////////////////////////////////////
function colorize(vf,x,y,clas){
	switch(clas){
	case NORMALOUT:
		vf.composite(gray,x,y);
		break;
	case NORMALIN:
		vf.composite(orange,x,y);
		break;
	case PROBVAL05:
		vf.composite(red,x,y);
		break;
	case PROBVAL02:
		vf.composite(purple,x,y);
		break;
	case PROBVAL01:
		vf.composite(blue,x,y);
		break;
	case PROBVAL005:
		vf.composite(green,x,y);
		break;
	case PROBVALERR:
		vf.composite(gray,x,y);
		break;
	}
}

////////////////////////////////////////
//
// parseFileName
//
////////////////////////////////////////
function parseFileName(str){
	// FIRST GET THE FILENAME STEM MINUS THE EXTENSION(S)
	var ar0 = str.split(".");
	var arr= ar0[0].split("_");
	// return data object:
	return {"stem":ar0[0],"ext":ar0[ar0.length-1],"date":arr[1],"time":arr[2],"od_os":arr[3],"machine":arr[4],"patient_id":arr[6]};
}

///////////////////////////////////////
//
// main:
//
///////////////////////////////////////


// NAME OF FILE TO PROCESS:
var vf_file_to_process="";
var vf_output_file="";

// RUN PDFTOPNG EXTERNAL PROCESS IF NEEDED (NORMALLY "YES"):
if(data.ext=="pdf"){
	
	var exec = require('child_process').exec;
	exec('pdftopng ' + vf_filename + " " + data.stem,
	// THIS IS THE CALLBACK:
	function callback(error, stdout, stderr){
		if(error){
			console.log("Error: "+error);
			return;
		}
		// GET HERE IF NO ERROR, SO PROCEED TO PROCESS:
		vf_file_to_process=data.stem+"-000001.png";
		vf_output_file    =data.stem+"-color.png" ;
		processVisualField(vf_file_to_process,vf_output_file);
	});
}else if(data.ext=="png"){
	// PROCESS PNG DIRECTLY:
	vf_file_to_process = vf_filename;
	vf_output_file     = data.stem+"-color.png" ;
	processVisualField(vf_file_to_process,vf_output_file);
}

return 0;

