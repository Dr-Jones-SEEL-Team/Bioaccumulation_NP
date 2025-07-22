%%Nanodextran Accumulation in Nanocellulose Time-Lapse Imaging Data Analyzer- 

%%Refresh MATLAB Environment
clc
close all
clear all
Launch Parellel Computing Pool
% parpool('local',10); %Enable parellel pool
Change MATLAB path and Add bfmatlab directory to path
% % Josh's Mac homepath
% homepath='/Users/joshuaprince/Library/CloudStorage/Box-Box/Quantum Biofilms/Processed Data/Synthetic-Quantum Biofilms/JP_190/JP_177_Chan1_Microcap1'; %Define home directory for code
% cd(homepath) %Change directory to this home path

% Josh's PC homepath
homepath='C:\Users\joshu\Box\Quantum Biofilms\Processed Data\Synthetic-Quantum Biofilms\JP_218\JP_218_Microcap1'; %Define home directory for code
cd(homepath) %Change directory to this home path

bfmatlabdir='bfmatlab'; %Specify directory to add
addpath(genpath(bfmatlabdir)); %Add the directory

functionscriptdir='subfunctions_v3'
addpath(genpath(functionscriptdir)); %Add directory
%%Analysis of Characterization Image
%%Read in the Characterization/Accumulation/Desorption Image
% file_path1='JP_190_Nanocellulose_Plain-PS_FITC-DEAE-150_20240707_Confocal_1.czi' %Load in Characterization Image
file_path2='JP_218_Nanocellulose_Plain-PS_FITC-DEAE-150_20240719_Confocal_5.czi' %Load in Accumulation Image
% file_path3='JP_177_Nanocellulose_Amino-PS_FITC-DEAE-150_20240413_Confocal_9.czi' %Load in Desorption Image
% file_paths={file_path1;file_path2;file_path3 ;    
%%Retrieve relevant metadata
reader = bfGetReader(file_path2); 
metadata = retrieve_metadata(file_path2);
numX=metadata(1); % image width, pixels
numY=metadata(2); % image width, pixels
numZ=metadata(3); % number of Z slices
numC=metadata(4); % number of channels
numP=metadata(5); % number of total planes
numI=metadata(6); % number of total images
locZ1=metadata(7); %Get top z-position (yes, everything is inverted in Z, might fix in post, might not, whatever)
locZ2=metadata(8); %Get bottom z-position (yes, everything is inverted in Z, might fix in post, might not, whatever)
locXc=metadata(9); %Get z-stack x-position (Center)
locYc=metadata(10); %Get z-stack y-position (Center)
sizeX=metadata(11); %Get the area covered by X-pixel
sizeY=metadata(12); %Get the area covered by X-pixel
sizeZ=metadata(13); %Get the area covered by X-pixel
wavelengthC1=metadata(14); %Get the emission wavelength for Channel 1
wavelengthC2=metadata(15); %Get the emission wavelength for Channel 2
wavelengthC3=metadata(16); %Get the emission wavelength for Channel 3

scaling= [sizeX,sizeY,sizeZ]; %Define the size of pixels in each spatial dimension
scaling=double(scaling); %Convert between MATLAB data formats
scaling_base=min(scaling);  %Define the base of the new scaling vector
for i=1:length(scaling)
    scaling(i)=round(scaling(i)/scaling_base,0);
end
zfactor=scaling(3); %Define factor needed to rescale the z-direction
%Leave room for other metadata I need to retrieve

%%Create Master Pixel-Value Data Matrices
for j=1:numC %Loops through number of channels on the file
    master_pixel_generator(file_path2,numX,numY,numZ,j); %Generate master pixel value matrix for Channel 1
end 
%%So, after trying to just load in the data as is into a giant array, it is pretty clear that this will be too much of a drain on memory. Which makes sense. These are large arrays of data. So, I'll have to be more clever about only ever calling subsets of data when using it. Should be possible. 
After moving over to running this script on a DCC virtual machine with boatloads of memory (but probably not enough CPUs, only 4), I was able to create these large data matrices. 
Segmenting Microspheres Channel
Goal is to generate a binary file partitioning pixel data matrixinto "in-microsphere" volume (binary value 1) and "non in-microspeheres volume" (binary value 0). 
datafilename=sprintf('datac3.mat');
microsphere_segmentation(datafilename)

%%Segmentation of Channel 2: Hydrogel
% Convert ImageJ  segementations into MATLAB .mat datafiles
coupon_zposition=ImageJ_convert(file_path2) %Save the z-plane with the largest amount of segmented hydrogel, use as coupon interface
Segmentation of Channel 1: Coupon
% Segment Coupon
datafilename=sprintf('datac1.mat');
coupon_segmenter(datafilename,coupon_zposition); %Create coupon volume below coupon position

% Remove microsphere volume from hydrogel segmentation
datafilename_hydrogel=sprintf('datac2_ImageJsegmented.mat');

%Remove coupon volume from hydrogel segementation
datafilename_coupon=sprintf('datac1_couponsegmented.mat');
mask_remover_binary(datafilename_hydrogel,datafilename_coupon)




%%Define water volume
datafilename_coupon=sprintf('datac1_couponsegmented.mat');
datafilename_microspheres=sprintf('datac3_OTSUed.mat');
datafilename_hydrogel=sprintf('datac2_ImageJsegmented_removebinarymask.mat');
water_segmenter(datafilename_hydrogel,datafilename_microspheres,datafilename_coupon) %Define water volume

% 3-D viewer of water segmentation

datafilename=sprintf('water.mat')
downF=2;
new_numX=round(numX/downF,0);
new_numY=round(numY/downF,0);
new_numZ=round(numZ/downF,0);
zstack_resizer(datafilename,new_numX,new_numY,new_numZ)
datafilename_resized=sprintf('water_resized.mat');
threeD_rendering(datafilename,scaling) %3-D Render the segemented volume in volumeViewer


%%Initialize Output Vector
%Define the three entries in the hdyrogel vector
stages={'Accumulation' ;

%Define Image Phases of Interest
phases={'Microcap';'Hydrogel';'Microspheres';'Water';'Coupon' ;

%Define variable types for table
varTypes={'double','double','double','double','double' ;

%Initiaite Output Table
export_table=table('Size',[1,5],'VariableTypes',varTypes,'VariableNames',phases,'RowNames',stages)

%%Quantifying Average Channel 1 values in Hydrogel (with Microspheres)
datafilename_pixeldata=sprintf('datac1.mat') ;
datafilename_binarymask=sprintf('datac2_ImageJsegmented_removebinarymask.mat'); %Grab hydrogel binary mask
export_table{1,'Hydrogel' =average_value(datafilename_pixeldata,datafilename_binarymask);
%%Quantifying Average Channel 1 values in Microsphere Volume
datafilename_pixeldata=sprintf('datac1.mat') ;
datafilename_binarymask=sprintf('datac3_OTSUed.mat') ;
export_table{1,'Microspheres' =average_value(datafilename_pixeldata,datafilename_binarymask);
%%Quantifying Average Channel 1 values in Water Volume
datafilename_pixeldata=sprintf('datac1.mat') ;
datafilename_binarymask=sprintf('water.mat') ;
export_table{1,'Water' =average_value(datafilename_pixeldata,datafilename_binarymask);
%%Quantifying Average Channel 1 values in Coupon Volume
datafilename_pixeldata=sprintf('datac1.mat') ;
datafilename_binarymask=sprintf('datac1_couponsegmented.mat') ;
export_table{1,'Coupon' =average_value(datafilename_pixeldata,datafilename_binarymask);
%%Export Nanodextran-concentration in phases matrix 
writetable(export_table,'JP_218_Microcap2_v3', 'WriteRowNames',true)
