close all;
clear;

VERSION                         = 1.0;

% add libraries & get folder locations to organize data
[general_anal_folder, electrodMap_folder, configFile_folder, sorted_data_folder] = ga_add_libraries();

% get experiment summary from 'config_file'
% this will generate 'recordingStruct'
%[config_filename, config_folder, ~]  = ...
%   uigetfile({'*.m','All Files (*.*)'}, 'Select config file', configFile_folder, 'MultiSelect', 'off');

% Pilot datasets expt1: (usable data)
%config_filename='Tommy_08132019_uncertaintyFix_config.m';
%config_filename='Tommy_08152019_uncertaintyFix_config.m';

% Expt 1:
%config_filename='Tommy_04222020_uncertaintyFix_config.m';

% Expt 2:
%config_filename='Tommy_04292020_uncertaintyFix_config.m'; % version 1(?)
%config_filename='Tommy_05062020_uncertaintyFix_config.m'; % noise
%config_filename='Tommy_05122020_uncertaintyFix_config.m'; % low amp (?)
config_filename='Tommy_05142020_uncertaintyFix_config.m'; % boarderline - family
%1
%config_filename='Tommy_05212020_uncertaintyFix_config.m'; % good - family
%2
%config_filename='Tommy_05232020_uncertaintyFix_config.m'; % good - family
%3
%config_filename='Tommy_05252020_uncertaintyFix_config.m'; %come back to
%4/28/2021
%config_filename='Tommy_05272020_uncertaintyFix_config.m';

config_folder ='/Volumes/share/share/users/Zoe/general_analysis/configFiles/Tommy/';

% Expt 1 JP
%config_filename='JP_06092020_uncertaintyFix_config.m';
%config_filename='JP_06112020_uncertaintyFix_config.m';

% Expt 2 JP
%config_filename='JP_06132020_uncertaintyFix_config.m';
%config_filename='JP_06182020_uncertaintyFix_config.m';

%config_folder ='/Volumes/share/share/users/Zoe/general_analysis/configFiles/JP/';


[filepath,filename,ext] = fileparts(config_filename);
funcHandle              = str2func(filename);
addpath(config_folder);
recordingStruct         = funcHandle();

% if you don't want to run the automated step in kilosort
% (i.e. you've already ran the automated part and wanted to test something
% else)
RUN_KILOSORT    = true;
recordingStruct = ga_run_kilosort(recordingStruct, RUN_KILOSORT);

% get individual experiments from a single recording
exptStruct_list = ga_get_stimulus_onsets(recordingStruct);
updated_exptStruct_list = [];

conCat = struct;
conCat.unit_spike_times=[];
conCat.non_blank_stim_conditions=[];
for i =1:numel(exptStruct_list)
    
    updated_exptStruct                         = ga_collect_spikes(exptStruct_list(i));
    updated_exptStruct_list                    = cat(1, updated_exptStruct_list, updated_exptStruct);
    
    % want reponse latency to be calculated across high contrast of all
    % experiments:
    if (contains(exptStruct_list(i).experiment_name, 'UncertaintyFix'))
        
        load([exptStruct_list(i).where_am_i exptStruct_list(i).who_am_i])
        
        non_blank_stim_conditions                   = nan(size(exptStruct.trial_contrast_list,1),1);
        cont_ind                                    = exptStruct.trial_contrast_list ==1;
        non_blank_stim_conditions(cont_ind)         = exptStruct.trial_ori_list(cont_ind);
        conCat.unit_spike_times                     = cat(1,conCat.unit_spike_times,exptStruct.unit_spike_times);
        conCat.non_blank_stim_conditions            = cat(1,conCat.non_blank_stim_conditions,non_blank_stim_conditions);
        
    end
end

% Calculate response latency across all experimental blocks (at high
% contrast): 
response_latency = get_population_response_latency(conCat.non_blank_stim_conditions, conCat.unit_spike_times);

for i = 1:numel(exptStruct_list)
    
    load([exptStruct_list(i).where_am_i exptStruct_list(i).who_am_i])
    % Save single response latency:
    exptStruct.('response_latency')=response_latency;
    
    
    %% Count spikes
    % response integration window (relative to stimulus onset)
    intg_0          = 0      + exptStruct.response_latency;
    intg_duration   = exptStruct.stimulus_on_duration;
    intg_1          = intg_0 + intg_duration;
    
    num_units                           = numel(exptStruct.cluster_list);
    
    % stimulus spike counts: responses to each stimulus presentation
    stimulus_spikeCounts = nan(length(exptStruct.stimulus_onsets), num_units);
    for i = 1 : length(exptStruct.stimulus_onsets)
        for j = 1 : num_units
            st              = exptStruct.unit_spike_times{i,j};
            %if(sum(isnan(st)) == 0 && ~isempty(st))
            if(sum(isnan(st)) == 0)
                valid_spike_idx = (st > intg_0) & (st < intg_1);
                stimulus_spikeCounts(i, j)  = nansum(valid_spike_idx);
            end
        end
    end
    exptStruct.('stimulus_spikeCounts') = stimulus_spikeCounts;
    exptStruct.('integration_duration') = intg_duration;
    exptStruct = orderfields(exptStruct);
    save(fullfile(exptStruct.where_am_i, exptStruct.who_am_i), 'exptStruct');
  
end
