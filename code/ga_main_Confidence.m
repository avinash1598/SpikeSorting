close all;
clear;

cd('C:\Users\avinash1598\Desktop\General Analysis New\General Analysis New\code')

VERSION                         = 1.0;
BASEDIR = 'C:\Users\avinash1598\Desktop\General Analysis New\General Analysis New\';
% NCHANRAW = 32;

% add libraries & get folder locations to organize data
[general_anal_folder, electrodMap_folder, configFile_folder, sorted_data_folder] = ga_add_libraries(BASEDIR);

%% Confidence project recordings:
observer = 'Ziggy';

%config_filename='Ziggy_05282021_confidence_config.m'; % 05-28-2021
%config_filename='Ziggy_06012021_confidence_config.m'; % 06-01-2021
%config_filename='Ziggy_06032021_confidence_config.m'; % 06-03-2021
%config_filename='Ziggy_06082021_confidence_config.m'; % 06-08-2021
%config_filename='Ziggy_06102021_confidence_config.m'; % 06-10-2021
%config_filename='Ziggy_06152021_confidence_config.m'; % 06-15-2021
%config_filename='Ziggy_06172021_confidence_config.m'; % 06-17-2021
%config_filename='Ziggy_06192021_confidence_config.m'; % 06-19-2021
%config_filename='Ziggy_06212021_confidence_config.m'; % 06-21-2021
%config_filename='Ziggy_07012021_confidence_config.m'; % 07-01-2021
%config_filename='Ziggy_08172021_confidence_config.m'; % 08-17-2021
config_filename='Ziggy_08212021_confidence_config.m'; % 08-17-2021

%config_filename='Ziggy_08242021_confidence_config.m'; % 08-24-2021
%config_filename='Ziggy_08272021_confidence_config.m'; % 08-27-2021

%config_filename='Ziggy_09082021_confidence_config.m'; % 09-08-2021
%config_filename='Ziggy_09152021_confidence_config.m'; % 09-15-2021 1x32
%config_filename='Ziggy_09182021_confidence_config.m'; % 09-18-2021 1x24 1x32
%config_filename='Ziggy_09222021_confidence_config.m'; % 09-22-2021 1x24 1x32
%config_filename='Ziggy_09252021_confidence_config.m'; % 09-25-2021 2x32
%config_filename='Ziggy_09302021_confidence_config.m'; % 09-25-2021 2x32

%config_filename='Friedrich_02052023_confidence_config.m'; % 02-05-2023 1x32
%config_filename='Friedrich_02082023_confidence_config.m'; % 02-08-2023 1x32
%config_filename='Friedrich_02112023_confidence_config.m'; % 02-11-2023 1x32
%config_filename='Friedrich_02132023_confidence_config.m'; % 02-11-2023 1x32
%config_filename='Friedrich_02152023_confidence_config.m'; % 02-11-2023 1x32

config_folder = ['C:\Users\avinash1598\Desktop\General Analysis New\General Analysis New\configFiles\' observer '\'];

[filepath,filename,ext] = fileparts(config_filename);
funcHandle              = str2func(filename);
addpath(config_folder);
recordingStruct         = funcHandle(electrodMap_folder);

% if you don't want to run the automated step in kilosort
% (i.e. you've already ran the automated part and wanted to test something
% else)
RUN_KILOSORT            = true; 
recordingStruct         = ga_run_kilosort(recordingStruct, RUN_KILOSORT);

% get individual experiments from a single recording
exptStruct_list = ga_get_stimulus_onsets(recordingStruct);
updated_exptStruct_list = [];

conCat                              = struct;
conCat.unit_spike_times             = [];
conCat.non_blank_stim_conditions    = [];

for i = 1:numel(exptStruct_list)
    
    updated_exptStruct = ga_collect_spikes(exptStruct_list(i));

   % updated_exptStruct_list = cat(1, updated_exptStruct_list, updated_exptStruct);
end
%%
 
% %response_latency = get_population_response_latency(conCat.non_blank_stim_conditions, conCat.unit_spike_times);

% for i = 1:numel(exptStruct_list)
% load([exptStruct_list(i).where_am_i exptStruct_list(i).who_am_i])
% exptStruct.('response_latency')=response_latency;
%     
%     
%     %% Count spikes
% % response integration window (relative to stimulus onset)
% intg_0          = 0      + exptStruct.response_latency;
% intg_duration   = exptStruct.stimulus_on_duration;
% intg_1          = intg_0 + intg_duration;
% 
% num_units                           = numel(exptStruct.cluster_list);
% 
% % stimulus spike counts: responses to each stimulus presentation
% stimulus_spikeCounts = nan(length(exptStruct.stimulus_onsets), num_units);
% for i = 1 : length(exptStruct.stimulus_onsets)
%     for j = 1 : num_units
%         st              = exptStruct.unit_spike_times{i,j};
%         %if(sum(isnan(st)) == 0 && ~isempty(st))
%         if(sum(isnan(st)) == 0)
%             valid_spike_idx = (st > intg_0) & (st < intg_1);
%             stimulus_spikeCounts(i, j)  = nansum(valid_spike_idx);
%         end
%     end
% end
% exptStruct.('stimulus_spikeCounts') = stimulus_spikeCounts;
% exptStruct.('integration_duration') = intg_duration;
% exptStruct = orderfields(exptStruct);
% save(fullfile(exptStruct.where_am_i, exptStruct.who_am_i), 'exptStruct');
%    
%     
% end
% 
% 
% 
% %%
% % if (contains(exptStruct_list(i).experiment_name, 'UncertaintyFix'))
% % response_latency = get_population_response_latency(conCat.non_blank_stim_conditions, conCat.unit_spike_times);
% % 
% % for i = 1:numel(exptStruct_list)
% %     load([exptStruct_list(i).where_am_i exptStruct_list(i).who_am_i])
% %     exptStruct.('response_latency')=response_latency;
% %     
% %     
% %     %% Count spikes
% %     % response integration window (relative to stimulus onset)
% %     intg_0          = 0      + exptStruct.response_latency;
% %     intg_duration   = exptStruct.stimulus_on_duration;
% %     intg_1          = intg_0 + intg_duration;
% %     
% %     num_units                           = numel(exptStruct.cluster_list);
% %     
% %     % stimulus spike counts: responses to each stimulus presentation
% %     stimulus_spikeCounts = nan(length(exptStruct.stimulus_onsets), num_units);
% %     for i = 1 : length(exptStruct.stimulus_onsets)
% %         for j = 1 : num_units
% %             st              = exptStruct.unit_spike_times{i,j};
% %             %if(sum(isnan(st)) == 0 && ~isempty(st))
% %             if(sum(isnan(st)) == 0)
% %                 valid_spike_idx = (st > intg_0) & (st < intg_1);
% %                 stimulus_spikeCounts(i, j)  = nansum(valid_spike_idx);
% %             end
% %         end
% %     end
% %     exptStruct.('stimulus_spikeCounts') = stimulus_spikeCounts;
% %     exptStruct.('integration_duration') = intg_duration;
% %     exptStruct = orderfields(exptStruct);
% %     save(fullfile(exptStruct.where_am_i, exptStruct.who_am_i), 'exptStruct');
% %     
% %   
% %     
% % end
% % 
% % end
