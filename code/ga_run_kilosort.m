function recordingStruct = ga_run_kilosort(recordingStruct, RUN_KILOSORT)
% ga_run_kilosort.m
% Convert raw recording (.pl2 file) to a format (.dat) for kilosort. 
% You will need to make a 'configuration file' that corresponds to the 
% experiment in order to run kilosort. Manual curation is
% required after this script.
%
% Would be great to put all of this into a GUI
% 
% 2/19/2019, yoon (yoonbai@utexas.edu)
% 3/14/2019, yoon, updated for Kilosort 2

VERSION                 = 1.0;

tic

if(~exist('recordingStruct','var') || ~isstruct(recordingStruct) )
    % add libraries & get folder locations to organize data
    [general_anal_folder, electrodMap_folder, configFile_folder, sorted_data_folder] = ga_add_libraries();

    % get experiment summary: this will produce 'recordingStruct'
    [config_filename, config_folder, ~]  = ...
        uigetfile({'*.m','All Files (*.*)'}, 'Select config file', configFile_folder, 'MultiSelect', 'off');
    [filepath,filename,ext] = fileparts(config_filename);
    funcHandle              = str2func(filename);
    addpath(config_folder);
    recordingStruct              = funcHandle();
end

if(~exist('RUN_KILOSORT','var'))
    RUN_KILOSORT = true;
end

% run KiloSort
if(RUN_KILOSORT)
    % Assign GPU
    GPU_ID                  = 1; %ceil(rand * 4); % randomly choose from 4 GPUs
    gpuDevice(GPU_ID); % reset

    if ~isfile(recordingStruct.dat_file_path) %% TODO: Remove edit
        % translate PL2 file to DAT file for KiloSort
        convert_pl2_to_dat(recordingStruct);
    end
    
    ops                 = recordingStruct.kilosort_params;
    if ~isfile(fullfile(ops.root, 'rez.mat'))
        % preprocess data to create temp_wh.dat
        % rez                 = preprocessDataSub(ops, NCHANRAW);
        rez                 = preprocessDataSub(ops);
        
        % time-reordering as a function of drift
        rez                 = clusterSingleBatches(rez);
        save(fullfile(ops.root, 'rez.mat'), 'rez', '-v7.3');
    else
        load(fullfile(ops.root, 'rez.mat'));
    end
    
    % main tracking and template matching algorithm
    rez                 = learnAndSolve8b(rez);
    
    % final merges
    rez                 = find_merges(rez, 1);
    
    % final splits by SVD
    rez                 = splitAllClusters(rez, 1);
    
    % final splits by amplitudes
    rez                 = splitAllClusters(rez, 0);
    
    % decide on cutoff
    rez                 = set_cutoff(rez);
    
    fprintf('found %d good units \n', sum(rez.good>0))
    
    % save results for Phy
    fprintf('Saving results to Phy  \n')
    rezToPhy(rez, ops.root);
    
    %% if you want to save the results to a Matlab file...
    % discard features in final rez file (too slow to save)
    rez.cProj   = [];
    rez.cProjPC = [];
    
    % save final results as rez2
    fprintf('Saving final results in rez2  \n')
    fname = fullfile(ops.root, 'rez2.mat');
    save(fname, 'rez', '-v7.3');

    % remove temporary file
    delete(ops.fproc);
    
   
end
fprintf('processed: %s\n continue with manual sorting...\n', recordingStruct.pl2_file_path);

toc