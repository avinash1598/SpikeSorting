function recordingStruct = ga_run_kilosort3_single_electrode_CMRsu(recordingStruct, RUN_KILOSORT)
% ga_run_kilosort.m
% Convert raw recording (.pl2 file) to a format (.dat) for kilosort. 
% You will need to make a 'configuration file' that corresponds to the 
% experiment in order to run kilosort. Manual curation is
% required after this script.
%
% Would be great to put all of this into a GUI
% 
% 2/19/2019, yoon (yoonbai@utexas.edu)
% 12/13/2022 JOM modified for dual recordings
            
VERSION                 = 1.0;

tic

if(~exist('RUN_KILOSORT','var'))
    RUN_KILOSORT = true;
end

% run KiloSort
if(RUN_KILOSORT)
    %first, convert data for both electrodes (takes a lot of time)
    % translate PL2 file to DAT file for KiloSort
    if ~exist(recordingStruct.dat_file_path.(recordingStruct.visual_area_1),'file') %|| ~exist(recordingStruct.dat_file_path.(recordingStruct.visual_area_2),'file')
        %convert_pl2_to_dat_dual_electrode(recordingStruct);
        convert_pl2_to_dat_CMRsu_single(recordingStruct);
    else
        h=input('.dat files found. Redo conversion (Y/[N])?   ','s');
        if strcmpi(h,'y')
            convert_pl2_to_dat_CMRsu(recordingStruct);
        end
    end
%keyboard
    [availableGPUs,gpuIndx] = gpuDeviceCount("available");
    if availableGPUs>1
        useGPUs = gpuIndx(1);
    else
        warning('GPUs seem busy. Please wait/fix and type "dbcont" to continue.')
        keyboard
        useGPUs = gpuIndx(1);
    end
    parpool('local',numel(useGPUs));
    spmd
        % Assign GPU
        %GPU_ID                  = 2;%ceil(rand * 4); % randomly choose from 4 GPUs
        gpuDevice(useGPUs(labindex)); % reset
        vArea=recordingStruct.visual_area{labindex};
        

        ops                 = recordingStruct.kilosort_params.(vArea);
    
        % preprocess data to create temp_wh.dat
        rez                = preprocessDataSub(ops);

        rez                = datashift2(rez, 1);

        [rez, st3, tF]     = extract_spikes(rez);

        rez                = template_learning(rez, tF, st3);

        [rez, st3, tF]     = trackAndSort(rez);

        rez                = final_clustering(rez, tF, st3);

        rez                = find_merges(rez, 1);



        fprintf('found %d good units \n', sum(rez.good>0))

        % save results for Phy
        fprintf('Saving results to Phy  \n')
        rezToPhy2(rez, ops.kilosort_folder);

        %% if you want to save the results to a Matlab file...
        % discard features in final rez file (too slow to save)
        rez.cProj = [];
        rez.cProjPC = [];

        % save final results as rez2
        fprintf('Saving final results in rez2  \n')
        fname = fullfile(ops.kilosort_folder, 'rez2.mat');
        ga_saveRez_dual_electrode(fname,rez)

        % remove temporary file
        % delete(ops.fproc);

        fprintf('processed: %s\n continue with manual sorting...\n', ops.kilosort_folder);
    end
%     %remove .dat
%     if exist(recordingStruct.dat_file_path.(recordingStruct.visual_area_1),'file')
%         delete(recordingStruct.dat_file_path.(recordingStruct.visual_area_1));
%     end
%     if exist(recordingStruct.dat_file_path.(recordingStruct.visual_area_2),'file')
%         delete(recordingStruct.dat_file_path.(recordingStruct.visual_area_2));
%     end
end
poolobj = gcp('nocreate');
delete(poolobj);
toc