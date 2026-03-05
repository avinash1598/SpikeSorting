function exptStruct = ga_collect_spikes(exptStruct, EXCLUDE_INACTIVE_INTERVALS)

VERSION                         = 1.0;

if(~exist('exptStruct', 'var') || ~isstruct(exptStruct) )
    % add libraries & get folder locations to reach database
    [general_anal_folder, electrodMap_folder, configFile_folder, sorted_data_folder] = ga_add_libraries();

    % select 'exptStruct': this struct contains everything about the experiment
    [expt_filename, expt_folder, ~] = ...
        uigetfile({'*.mat','All Files (*.*)'}, 'Select exptStruct file', sorted_data_folder, 'MultiSelect', 'off');
    [expt_filepath, filename,ext]   = fileparts(expt_filename);
    load(fullfile(expt_folder, expt_filename), 'exptStruct');
end

if(~exist('EXCLUDE_INACTIVE_INTERVALS', 'var'))
    % exclude inactive intervals by default
    EXCLUDE_INACTIVE_INTERVALS      = false;
end
EXCLUDE_INACTIVE_INTERVALS      = false; % added 4/1/2020
%% load results from kilosort (only works after running 'ga_run_kilosort.m') 
params.excludeNoise                 = true;
kilsosortStruct                     = loadKSdir(exptStruct.data_folder, params);

exptStruct.('cluster_list')         = kilsosortStruct.cids;
exptStruct.('cluster_group')        = kilsosortStruct.cgs;
exptStruct.('spike_timestamps')     = kilsosortStruct.st;
exptStruct.('spike_clusters')       = kilsosortStruct.clu;

%% collect spike timestamps across all units
stim_presentations                  = unique(exptStruct.stimulus_onsets);
num_presentations                   = numel(stim_presentations);
num_units                           = numel(exptStruct.cluster_list);

if(EXCLUDE_INACTIVE_INTERVALS)
    
    BIN_SIZE = 1; % second
    THRESHOLD_Z = -.5;
    THRESHOLD_LENGTH = 15;
    
    %take mean and var of unit over entire recording
    edge_rec = exptStruct.spike_timestamps(1):BIN_SIZE:exptStruct.spike_timestamps(end);
    % zscore per unit in this expt block:
    EDGES  =  exptStruct.start_time :BIN_SIZE: exptStruct.end_time;
    num_bins = numel(EDGES); % 1 second bins
    zscoremat = nan(num_bins-1,num_units);
for i = 1:num_units
    % mu and var based on bining entire recording
     unit_st_idx     = (exptStruct.spike_clusters == exptStruct.cluster_list(i));
     trial_st        = exptStruct.spike_timestamps(unit_st_idx);
    [binned_cluster_st_rec, ~]      = histcounts(trial_st, edge_rec);
     mu_rate = mean(binned_cluster_st_rec)./BIN_SIZE;
    var_rate  = var(binned_cluster_st_rec)./BIN_SIZE;
    
    % within expt zscore
    unit_st_idx     = (exptStruct.spike_clusters == exptStruct.cluster_list(i));
    trial_st        = exptStruct.spike_timestamps(unit_st_idx);
    [binned_cluster_st, ~]      = histcounts(trial_st,EDGES);
    
  zscoremat(:,i) = ((binned_cluster_st./BIN_SIZE) - mu_rate)/sqrt(var_rate);
  
  ind=(zscoremat(:,i)<-THRESHOLD_Z);
  loc = find(ind);
  S=zeros(size(loc));
  for iL=1:length(loc)-THRESHOLD_LENGTH
     
     if sum(ind(loc(iL):loc(iL)+THRESHOLD_LENGTH))==THRESHOLD_LENGTH
         S(iL)=1;
     end
  end
  zscoremat(loc(logical(S)),i)=nan;
end

    % exclude inactive periods
    exclude_intervals               = cell(num_units, 1);
    for i = 1:num_units
%         unit_st_idx     = (exptStruct.spike_clusters == exptStruct.cluster_list(i));
%         trial_st        = exptStruct.spike_timestamps(unit_st_idx);
% 
%         [binned_cluster_st, ~]      = histcounts(trial_st, EDGES_S);
%         average_rate                = binned_cluster_st ./ BIN_DURATION_S;
%         % normalize by top 10% of activity
%         [sorted_rates, ~]           = sort(average_rate, 'descend');
%         max_rate                    = nanmean(sorted_rates(1:round(0.1*numel(average_rate))));
%         norm_rate                   = average_rate./max_rate;

        valid_bins                  = isfinite(zscoremat(:,i));

        unit_exclude_intervals      = [];
        start_interval_bin          = nan;
        end_interval_bin            = nan;
        
        % there could be multiple intervals of inactivity
        for k = 1:length(valid_bins)
            
            if(valid_bins(k) == false && isnan(start_interval_bin))
                start_interval_bin          = k;
                
            elseif(valid_bins(k) == true && ~isnan(start_interval_bin) && isnan(end_interval_bin))
                end_interval_bin            = k - 1;
                nan_interval                = [EDGES(start_interval_bin), EDGES(end_interval_bin + 1)];
                unit_exclude_intervals      = cat(1, unit_exclude_intervals, nan_interval);
                
                % reset for another potential inactive interval
                start_interval_bin          = nan;
                end_interval_bin            = nan;
                
            elseif(k == length(valid_bins) && ~isnan(start_interval_bin) && isnan(end_interval_bin)) % sub-threshold activity till the end
                end_interval_bin            = k;
                nan_interval                = [EDGES(start_interval_bin), EDGES(end_interval_bin)];
                unit_exclude_intervals      = cat(1, unit_exclude_intervals, nan_interval);
                
                % reset for another potential inactive interval
                start_interval_bin          = nan;
                end_interval_bin            = nan;
            end
            
        end % end of k bins
        
        exclude_intervals{i}        = unit_exclude_intervals;
    end
    exptStruct.exclude_intervals    = exclude_intervals;
end

% collect spike times for each stimulus, for each unit
% The time window starts before stim onset & extends beyond stim offset
num_stimuli         = numel(exptStruct.stimulus_onsets);
% list of spike times. Timestamps are anchored to zero
unit_spike_times    = cell(num_stimuli, num_units);
% list of spike counts
unit_spike_counts   = nan(num_stimuli,  num_units);

stimulus_duration   = exptStruct.stimulus_on_duration; % for basic char could use what acutally shown
PRE_STIM_INTERVAL   = .05; % collect spikes prior to stimulus onset
POST_STIM_INTERVAL  = .2;%min([exptStruct.stimulus_off_duration, 0.200]); % continue collecting spikes after offset

%keyboard
for i = 1:num_stimuli
    
    % collect spikes for the PSTH
    psth_t0         = exptStruct.stimulus_onsets(i) - PRE_STIM_INTERVAL;
    psth_t1         = exptStruct.stimulus_onsets(i) + stimulus_duration + POST_STIM_INTERVAL;
    
    i_spikes_idx    = (exptStruct.spike_timestamps > psth_t0) & (exptStruct.spike_timestamps < psth_t1);
    i_spikeTimes    = exptStruct.spike_timestamps(i_spikes_idx);
    i_spikeClusters = exptStruct.spike_clusters(i_spikes_idx);
    
    for j = 1:num_units
        unit_st_idx = (i_spikeClusters == exptStruct.cluster_list(j));
        trial_st     = i_spikeTimes(unit_st_idx);
        
        % check if t0,t1 falls under the 'excluding interval'
        if(EXCLUDE_INACTIVE_INTERVALS)
            excludeFlag     = false;
            excludeList     = exptStruct.exclude_intervals{j};
            for k = 1:size(excludeList,1)
                excludeFlag = excludeFlag | (psth_t0 > excludeList(k,1) & psth_t0 < excludeList(k,2));
                excludeFlag = excludeFlag | (psth_t1 > excludeList(k,1) & psth_t1 < excludeList(k,2));
            end
            
            if(excludeFlag)
                % IMPORTANT: NaN indicates that this stimulus stimulus
                % presentation should be excluded due to inactivity. 
                % DO NOT COUNT NaN's AS ZERO SPIKES!
                unit_spike_times{i, j}  = nan;
            else
                % anchor spike times to stimulus onset
                unit_spike_times{i, j}  = trial_st -  exptStruct.stimulus_onsets(i);
                
                assert(~(~isempty(trial_st) & sum(isnan(trial_st)) == length(trial_st)), 'spike times are all NaNs !!!');
            end
        else
            % anchor spike times to stimulus onset
            unit_spike_times{i, j}  = trial_st -  exptStruct.stimulus_onsets(i);
        end
        
        
    end
    
end
exptStruct.('unit_spike_times')     = unit_spike_times;
exptStruct.('PRE_STIM_INTERVAL')    = PRE_STIM_INTERVAL;
exptStruct.('POST_STIM_INTERVAL')   = POST_STIM_INTERVAL;

%% RESPONSE LATENCY
if(contains(exptStruct.experiment_name,'Basic Characterization'))
        uniq_ori    = unique(exptStruct.trial_ori_list);
        uniq_sf     = unique(exptStruct.trial_sf_list);
        uniq_size   = unique(exptStruct.trial_size_list);
        
        % exclude NaN's ('unique()' treats each NaN as a unique value)
        uniq_ori(isnan(uniq_ori))   = [];
        uniq_sf(isnan(uniq_sf))     = [];
        uniq_size(isnan(uniq_size)) = [];
        
        
        [ori_mesh, sf_mesh, size_mesh] = meshgrid(uniq_ori, uniq_sf, uniq_size);
        uniq_cond   = [ori_mesh(:), sf_mesh(:), size_mesh(:)];
        
        num_uniq_cond   = length(uniq_cond);
        uniq_cond_id    = 1:num_uniq_cond;
        cond_id         = nan(numel(exptStruct.stimulus_onsets), 1);
        for i = 1:num_uniq_cond
            cond_logical_idx = ...
                (exptStruct.trial_ori_list  == uniq_cond(i, 1) & ...
                exptStruct.trial_sf_list   == uniq_cond(i, 2)  & ...
                exptStruct.trial_size_list == uniq_cond(i, 3) );
            
            cond_id(cond_logical_idx)  = uniq_cond_id(i);
        end
        exptStruct.('cond_id')      = cond_id;
        non_blank_stim_conditions   = exptStruct.cond_id;
        
elseif(contains(exptStruct.experiment_name, 'Natural Sequences'))
        
        [movie_frames_list, movie_frames_cell_list, movie_titles, BLANK] = get_movie_frames(PILOT_VERSION);
        assert(isequal(sort(unique(exptStruct.stimulus_images)),sort(unique(movie_frames_list))),'Stimulus image ID mismatch!');
        
        exptStruct.('cond_id')          = exptStruct.stimulus_images;
        exptStruct.('movie_frame_id')   = movie_frames_cell_list;
        exptStruct.('movie_titles')     = movie_titles;
        exptStruct.('BLANK')            = BLANK;
        
        non_blank_stim_conditions   = exptStruct.stimulus_images;
        non_blank_stim_conditions(non_blank_stim_conditions == BLANK) = [];
        
   elseif(contains(exptStruct.experiment_name, 'UncertaintyFix')) %
% %   comented becuase reponse latency calculated across experimental blocks
% 
%        BLANK=0;
%        exptStruct.('BLANK')            = 0;
%         non_blank_stim_conditions=nan(378,1);
%         cont_ind=exptStruct.trial_contrast_list ==1;% | exptStruct.trial_contrast_list ==.39;
%         non_blank_stim_conditions(cont_ind) = exptStruct.trial_ori_list(cont_ind);
%        % non_blank_stim_conditions(non_blank_stim_conditions == BLANK) = [];     
%         %   non_blank_stim_conditions(isnan(non_blank_stim_conditions)) = [];   %there are nans in the list for unsucessful trials

elseif(contains(exptStruct.experiment_name, 'Confidence_BasicChar'))
 % Unique conditionns (dont include dispersion because not unique)
 non_blank_stim_conditions  =nan(size(exptStruct.stimulus_images,1),1);
 
 [uniqCond,~] = unique([exptStruct.trial_contrast_list exptStruct.trial_ori_list],'row');
 for iU = 1:length(uniqCond)
     if uniqCond(iU,1) ==1 % HC stimulus
         trials = find(exptStruct.trial_contrast_list ==uniqCond(iU,1) & exptStruct.trial_ori_list ==uniqCond(iU,2));
         non_blank_stim_conditions(trials)=iU;
     end
 end
 %keyboard
 

elseif(contains(exptStruct.experiment_name, 'Confidence') && ~contains(exptStruct.experiment_name, 'BasicChar')) % not best 

        % Define unique stimulus conditions:
        contrasts   = exptStruct.trial_contrast_list(isfinite(exptStruct.trial_contrast_list));
        oris        = exptStruct.trial_ori_list(isfinite(exptStruct.trial_ori_list));
        
        conds = unique([contrasts oris],'rows');
         
        non_blank_stim_conditions  =nan(size(exptStruct.trial_contrast_list,1),1);

        for iConds=1:length(conds)
            if conds(iConds,1)==1 %HC only
           ind = find([exptStruct.trial_contrast_list== conds(iConds,1) & exptStruct.trial_ori_list == conds(iConds,2) ]);
           non_blank_stim_conditions(ind)= iConds;
            end
        end
      %  keyboard
         %non_blank_stim_conditions( non_blank_stim_conditions==0)=nan;
        %%
       % exptStruct.('cond_id')          = exptStruct.trial_contrast_list;%stimulus_images;
        %non_blank_stim_conditions   =isfinite( exptStruct.trial_contrast_list);
        %non_blank_stim_conditions(isnan(non_blank_stim_conditions))=[];
      % keyboard
    elseif(contains(exptStruct.experiment_name, 'Your experiment name'))
  
else 
   
   error('undefined experiment');
end


% % for now (3-26-2020) will have unique pop response latency per expt block
if(contains(exptStruct.experiment_name, 'Confidence'))
%exptStruct.('response_latency') = get_population_response_latency(non_blank_stim_conditions, exptStruct.unit_spike_times);
exptStruct.('response_latency') = get_response_latency(non_blank_stim_conditions, exptStruct.unit_spike_times);
%exptStruct.('response_latency') = 0;
%% Count spikes
% response integration window (relative to stimulus onset)
intg_0          = 0      + exptStruct.response_latency;
intg_duration   = exptStruct.stimulus_on_duration;
intg_1          = intg_0 + intg_duration;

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
% end
%exptStruct.where_am_i = erase(exptStruct.where_am_i,'/home/');
%exptStruct.where_am_i =['/Volumes/' exptStruct.where_am_i] ;
end
%keyboard
 save(fullfile(exptStruct.where_am_i, exptStruct.who_am_i), 'exptStruct');
end
%% END OF COMMON PIPELINE



    