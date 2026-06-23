#!/usr/local/bin/node
/////////////////////////////////////////////////////////////////////////////////
//
// gprocessor.sh
//
// GLAUCOMA PROGRESSION REPORT PVALUE DATA EXTRACTION SCRIPT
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
var xstt1 =  930;
var ystt1 = 1135;

//////////////////////////////////////////////////////////////////
//
// INTERVAL IN PIXELS (AVERAGED) BETWEEN BLOCK GRAPHIC ELEMENTS:
//
//////////////////////////////////////////////////////////////////
//var interval =24.4;
var xinterval =24.7;
var yinterval =24.5;

///////////////////////////////////////////////////////////////////////////
//
// isWhite() : Returns TRUE if the value is whiter than a certain gray point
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
	// return TRUE if value is whiter than a certain gray point:
	//
	var threshold = 0.75*255;
	return (avg>threshold);
}

//
// THESE ARE GLOBAL CONSTANTS USED BY CLASSIFY, ETC:
//
var NORMALOUT    = 0;
var NORMALIN     = 1;
var DETERIORATE1 = 2;
var DETERIORATE2 = 3;
var DETERIORATE3 = 4;
var OUTOFRANGE   = 5;
var PROBVALERR   = 6;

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
	
	// 2017.02.16.ET:
	var pattern = [];
	
	// SET TO true TO DEBUG THE PATTERN (DEFAULT IS false):
	var PATTERN_DEBUG=false;
	
	for(var yy=y;yy<y+sz;yy++){
		var row="";
		var runOfBlack=false;
		var runOfBlackCount=0;
		for(var xx=x;xx<x+sz;xx++){
			if(isWhite(imageData,xx,yy)){
				// DEBUG: 
				if(PATTERN_DEBUG){
					row+="▒"; // a WHITE pixel
				}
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
				// DEBUG 
				if(PATTERN_DEBUG){
					row+="█"; // a BLACK pixel
				}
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
		/////////////////////////////
		//
		// 2017.02.17.ET ADDENDUM:
		//
		/////////////////////////////
		if(runOfBlackCount){
			if(!pattern.length || runOfBlackCount!=pattern[pattern.length-1]){
				pattern.push(runOfBlackCount);
			}
		}
		// DEBUG: 
		if(PATTERN_DEBUG){
			console.log(row);
		}
	}
	/////////////////////////////////////////////////////
	//
	// PHASE TWO: CLASSIFY:
	//
	/////////////////////////////////////////////////////
	// DEBUG: console.log("W="+whiteCount+" B="+blackCount+" MROB="+maxRunOfBlackCount);
	// DEBUG: console.log("");
	
	// CONDENSE THE PATTERN INTO A PATTERN STRING:
	var patternString="";
	for(var i=0;i<pattern.length;i++){
		patternString+=pattern[i];
	}
	// DEBUG:
	if(PATTERN_DEBUG){
		console.log("PATTERN: " + patternString + "\tCOUNT: " + blackCount );
	}
	
	if(patternString==""){
		return NORMALOUT;
	}else if(patternString=="1" && blackCount<=10){
		return NORMALIN;
	}else if(patternString=="121" && blackCount>20 && blackCount<40){
		return DETERIORATE1;
	}else if(patternString=="121" && blackCount>50 ){
		return DETERIORATE2;
	}else if(patternString=="1" && blackCount>80 && blackCount<100){
		return DETERIORATE3;
	}else if(patternString=="212"){
		return OUTOFRANGE;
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
	case DETERIORATE1:
		r += "D1";
		break;
	case DETERIORATE2:
		r += "D2";
		break;
	case DETERIORATE3:
		r += "D3";
		break;
	case OUTOFRANGE:
		r += "X";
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
	var TDV = "GPA";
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
		var problemInProgressionAnalysis=0;
		
		//////////////////////////////////////////////////
		//
		// PROGRESSION ANALYSIS SECTION:
		//
		//////////////////////////////////////////////////
		ds += DLM + TDV ;
		
		
		for(var j=0;j<8;j++){
			var y = ystt1 + j*yinterval;
			for(var i=0;i<10;i++){
				var x = xstt1 + i*xinterval;
				var clas = classify(vf.bitmap,x,y,size);
				colorize(vf,x,y,clas);
				dss += formatColumn(clas);
				
				if(clas===NORMALOUT){
					outOfBoundsCount++;
				}
			}
		}
		if(outOfBoundsCount>28){
			// There is a problem with the PROGRESSION ANALYSIS graph,
			// So blank out all of the data:
			ds += empty80Columns;
			problemInProgressionAnalysis++;
		}else{
			// Get here if the graph is ok, so add the data columns:
			ds += dss;
		}
		
		// SAVE THE COLORIZED OUTPUT FILE:
		vf.write(output_file);
		
		// WRITE THESE MESSAGES TO STDERR, IF AT ALL:
		console.error(COLOR_BLU + "Input : " + file_to_process + " processed!" + NO_COLOR );
		console.error(COLOR_GRN + "Output: " + output_file     + " written!"   + NO_COLOR );
		if(problemInProgressionAnalysis){
			console.error(COLOR_RED + "WARNING: The PROGRESSION ANALYSIS graph is missing or has irregularities." + NO_COLOR );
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
	case DETERIORATE1:
		vf.composite(purple,x,y);
		break;
	case DETERIORATE2:
		vf.composite(blue,x,y);
		break;
	case DETERIORATE3:
		vf.composite(green,x,y);
		break;
	case OUTOFRANGE:
	case PROBVALERR:
		vf.composite(red,x,y);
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

