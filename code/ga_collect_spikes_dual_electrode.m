function exptStruct = ga_collect_spikes_dual_electrode(recordingStruct, exptStruct)

VERSION                         = 2.0;
 

%% load sorted spikes 
exptStruct.('cluster_list')         = recordingStruct.cluster_list;
exptStruct.('cluster_group')        = recordingStruct.cluster_group;
exptStruct.('cluster_channel')     = recordingStruct.('cluster_channel');
exptStruct.('cluster_amplitudes')  = recordingStruct.('cluster_amplitudes');
exptStruct.('cluster_rates')       = recordingStruct.('cluster_rates');
expt_interval_idx                   = (recordingStruct.spike_timestamps > exptStruct.start_time) & ...
                                      (recordingStruct.spike_timestamps < exptStruct.end_time);
exptStruct.('spike_timestamps')     = recordingStruct.spike_timestamps(expt_interval_idx);
exptStruct.('spike_clusters')       = recordingStruct.spike_clusters(expt_interval_idx);
exptStruct.('unitAreaId')           = recordingStruct.('unitAreaId');
exptStruct.('unitArea')             = recordingStruct.('unitArea');

 

%% collect spike timestamps across all units
num_units           = numel(recordingStruct.cluster_list);
% 
% collect spike times for each trial, for each unit
num_trials          = min(length(exptStruct.trial_fp_on_list),length(exptStruct.pldaps_trial_complete_time)); % starting from FP_ON

%list of spike times. Timestamps are anchored to zero (for drawing PSTHs)
unit_spike_times    = cell(num_trials, num_units);

 
for i = 1:num_trials  
   
    % collect spikes for the PSTH
    psth_t0         = exptStruct.trial_fp_on_list(i) -0.5 ; % 500 ms before fpon
    psth_t1         = psth_t0 + exptStruct.pldaps_trial_complete_time(i) + 1;  
    
    i_spikes_idx    = (exptStruct.spike_timestamps > psth_t0) & (exptStruct.spike_timestamps < psth_t1);
    i_spikeTimes    = exptStruct.spike_timestamps(i_spikes_idx);
    i_spikeClusters = exptStruct.spike_clusters(i_spikes_idx);
    
    for j = 1:num_units
        unit_st_idx  = (i_spikeClusters == exptStruct.cluster_list(j));
        trial_st     = i_spikeTimes(unit_st_idx);
        % anchor spike times to trial onset
        unit_spike_times{i, j}      = trial_st - exptStruct.trial_fp_on_list(i);  
    end 
end
exptStruct.('unit_spike_times')     = unit_spike_times;
 
exptStruct = orderfields(exptStruct);





    