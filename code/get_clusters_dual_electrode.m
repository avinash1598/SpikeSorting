function recordingStruct    = get_clusters_dual_electrode(recordingStruct)

 
 

%% get digital events (timestamps)
% Mode 3 -- strobed events
STROBE_CHANNEL_ID               = 257;
    
% PLEXON timestamps: get strobed events
[nevs, tsevs, svStrobed]        = plx_event_ts(recordingStruct.pl2_file_path, STROBE_CHANNEL_ID);
recordingStruct.('start_time')  = tsevs(1);
recordingStruct.('end_time')    = tsevs(end);

%% load results from kilosort (works after running 'ga_run_kilosort.m') 
params.excludeNoise = true;
%ks1     = loadKSdir(recordingStruct.phy_folder.(recordingStruct.visual_area{1}) , params);
ks1     = loadKSdir(recordingStruct.kilosort_folder.(recordingStruct.visual_area{1}) , params);

recordingStruct.('cluster_list')        = [ks1.cids ];
recordingStruct.('cluster_group')       = [ks1.cgs ];
%recordingStruct.('cluster_channel')     = [ks1.channels +...
   % size(recordingStruct.ironclust_params.(recordingStruct.visual_area{1}).chanMap,1)];
%recordingStruct.('cluster_amplitudes')  = [ks1.amplitudes ];
%recordingStruct.('cluster_rates')       = [ks1.rates ];
[h,hI]= sort([ks1.st]);

recordingStruct.('spike_timestamps')    = h;
h=[ks1.clu; ];
recordingStruct.('spike_clusters')      = h(hI);
recordingStruct.('num_units')           = numel(recordingStruct.cluster_list);
recordingStruct.('unitAreaId')          = [ones(1,length(ks1.cids)) ];
recordingStruct.('unitArea')            = recordingStruct.visual_area(recordingStruct.('unitAreaId'));

keyboard
if strcmp(recordingStruct.nProbe,'2')
ks2     = loadKSdir(recordingStruct.phy_folder.(recordingStruct.visual_area{2}) , params);


recordingStruct.('cluster_list')        = [ks1.cids ks2.cids+500*ceil(numel(ks1.cids)/500)];
recordingStruct.('cluster_group')       = [ks1.cgs ks2.cgs];
recordingStruct.('cluster_channel')     = [ks1.channels ks2.channels+...
    size(recordingStruct.ironclust_params.(recordingStruct.visual_area{1}).chanMap,1)];
recordingStruct.('cluster_amplitudes')  = [ks1.amplitudes ks2.amplitudes];
recordingStruct.('cluster_rates')       = [ks1.rates ks2.rates];
[h,hI]= sort([ks1.st; ks2.st]);
recordingStruct.('spike_timestamps')    = h;
h=[ks1.clu; ks2.clu+500*ceil(numel(ks1.cids)/500)];
recordingStruct.('spike_clusters')      = h(hI);
recordingStruct.('num_units')           = numel(recordingStruct.cluster_list);
recordingStruct.('unitAreaId')          = [ones(1,length(ks1.cids)) 2*ones(1,length(ks2.cids))];
recordingStruct.('unitArea')            = recordingStruct.visual_area(recordingStruct.('unitAreaId'));
end
recordingStruct                         = orderfields(recordingStruct);
 


%end % end of function
