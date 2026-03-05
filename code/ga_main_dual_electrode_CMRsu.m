%let's have one(!) script that does everything (in different, numbered sections, and if things change, we can do a. and b. versions)

%% 1. create recordingStruct (provide recording settings) and run Kilosort
close all;
clear;
   
VERSION                         = 3.0;

% folders
default_folders=struct();
default_folders.general             = '/media/data/share/users/Zoe/general_analysis/'; 
default_folders.electrodeMaps       = fullfile(default_folders.general, 'electrodeMaps/');
default_folders.configFile          = fullfile(default_folders.general, 'configFiles/');
default_folders.sorted_meta         = fullfile(default_folders.general, 'sortingMetaData3u/');
default_folders.sorted_results      = fullfile(default_folders.general, 'sortedData/');

% add libraries
library_path            = fullfile(default_folders.general, 'libraries/');
addpath(genpath(library_path));

h=input('Choose an existing recording_config file for this experiment (Y/[N])?','s');
if strcmpi(h,'y')
    [h,hp] = uigetfile({'*.mat'}, 'Select config file', default_folders.configFile, 'MultiSelect', 'off');
    load(fullfile(hp,h))
else
    %default: provide recording parameter and create a config file
    recordingStruct=ga_dual_recording_config_CMRsu(default_folders);%need to handle existing structures within that function 
end

% if you don't want to run the automated step in kilosort 
% (i.e. you've already ran the automated part and wanted to test something
% else)
%TODO: need an option for a second .pl2 file
if ~isfield(recordingStruct,'kilosort_done') || ~recordingStruct.kilosort_done
    RUN_KILOSORT=true;
    recordingStruct = ga_run_kilosort3_dual_electrode_CMRsu(recordingStruct, RUN_KILOSORT);%doesn't seem to do anything else...
    recordingStruct.kilosort_done=true;
else
    RUN_KILOSORT    = false;
end

%save result
save([default_folders.configFile recordingStruct.config_filename], 'recordingStruct')
save([default_folders.configFile recordingStruct.config_filename '.bak'], 'recordingStruct')
%% 2. Run phy and sort the data (in both folders)
% cd ../Kilosort_V1/
% phy extract-waveforms params.py
% env QTWEBENGINE_CHROMIUM_FLAGS="--single-process" phy template-gui params.py

%% 3. Extract clusters, create experiment structs, combine them into a single file

% In case we are starting the MATLAB session from here:
if ~exist("recordingStruct","var")
    close all;
    clear;
    % folders
    default_folders=struct();
    default_folders.general     = '/media/data/share/users/Gaby/general_analysis/'; 
    default_folders.configFile       = fullfile(default_folders.general, 'configFiles/');
    
    % add libraries
    library_path            = fullfile(default_folders.general, 'libraries/');
    addpath(genpath(library_path));
    [h,hp] = uigetfile('*.mat', 'Select config file', default_folders.configFile, 'MultiSelect', 'off');
    load(fullfile(hp,h))
end

% get clusters from kilosort
% needs KILOSORT, PL2
if isfield(recordingStruct,'pl2_file_path_2')
    recordingStruct = get_clusters_dual_electrode_dual_pl2(recordingStruct);
else
    recordingStruct = get_clusters_dual_electrode(recordingStruct);
end
%don't save here as this step produces a large file.
%save([default_folders.configFile recordingStruct.config_filename], 'recordingStruct')

% get individual experiments from a single recording
% needs PL2; get_timeStamps_odm_dual_electrode needs PL2, PDS
exptStruct_list             = ga_get_event_onsets_dual_electrode(recordingStruct);

%add spikes (ODM)
q=find(cellfun(@(X) strcmp(X,'ODM'),recordingStruct.experiment_shortcuts));
ODM_exptStruct_list    = [];
for i = 1:numel(q)
    exptStruct                  = ga_collect_spikes_dual_electrode(recordingStruct, exptStruct_list{q(i)});
    save(exptStruct.exptStruct_filepath, 'exptStruct');
    ODM_exptStruct_list         = cat(1, ODM_exptStruct_list, exptStruct);
end

odmFileName        = ['ODMstruct_' ODM_exptStruct_list(1).subject '_', ODM_exptStruct_list(1).date,'.mat'];
odmFilePath    = fullfile(recordingStruct.default_folders.sorted_meta, 'ODM', odmFileName);

fprintf('saving %s \n',odmFilePath);
save(odmFilePath, 'ODM_exptStruct_list');


%add spikes (FlexBC)
q=find(cellfun(@(X) strcmp(X,'FlexBC'),recordingStruct.experiment_shortcuts));
ODM_exptStruct_list    = [];
for i = 1:numel(q)
    exptStruct                  = ga_collect_spikes_dual_electrode(recordingStruct, exptStruct_list{q(i)});
    save(exptStruct.exptStruct_filepath, 'exptStruct');
    ODM_exptStruct_list         = cat(1, ODM_exptStruct_list, exptStruct);
end

odmFileName        = ['ODMstruct_' ODM_exptStruct_list(1).subject '_', ODM_exptStruct_list(1).date,'.mat'];
odmFilePath    = fullfile(recordingStruct.default_folders.sorted_meta, 'ODM', odmFileName);

fprintf('saving %s \n',odmFilePath);
save(odmFilePath, 'ODM_exptStruct_list');
%% 4. repackage ODM

odmStruct=repackage_ODM_dual_electrode(ODM_exptStruct_list,recordingStruct);

%% 5. collect Eyelink data
odmEyelink_filename = ['ODM_' ODM_exptStruct_list(1).subject '_', ODM_exptStruct_list(1).date,'_saccTimesFixed.mat'];
odmEyelink_filepath    = fullfile(recordingStruct.default_folders.sorted_meta, 'ODM', odmEyelink_filename);
% needs PDS
T=getSaccTimes1000Hz_dual_electrode(recordingStruct);
%% 6. PSTHstructMakerRedo
odmSorted_filename = ['ODM_' ODM_exptStruct_list(1).subject '_', ODM_exptStruct_list(1).date,'_fullPSTHstruct.mat'];
odmSorted_filepath    = fullfile(recordingStruct.default_folders.sorted_results, 'ODM', odmSorted_filename);
D=PSTHstructMakerRedo_dual_electrode(odmStruct);

%save(odmSorted_filepath,'D', '-v7.3')

%% 7. saccade times
% Add saccade times to psth structs
cueAlignedSaccTimes = T.cueAlignedSaccTimes ;
D.('cueAlignedSaccTimesFixed') = cueAlignedSaccTimes;

save(odmSorted_filepath,'D', '-v7.3')
