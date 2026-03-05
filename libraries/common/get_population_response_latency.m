function response_latency = get_population_response_latency(non_blank_stim_conditions, pop_spike_times)

% Estimate response latency, by looking at the variance across average
% tunings. Tuning curves would have maximum modulation near the true
% response latency. This can be estimated by taking the variance of
% responses to each stimulus about the overall mean.
%
% INPUTS:
% (1) non_blank_stim_conditions: 1D array of conditions for each stimulus
% presentation. don't include blanks
% (2) pop_spike_times: cell matrix in the formate of [no. stimulus presentations] x [no. units]

% estimate latency within the following time window (all units are in
% seconds)
LATENCIES       = 0.010 : 0.001 : 0.100;
START_TIME      = 0; % relative to stimulus onset
ENDTIME         = 0.100;
BINSIZE         = 0.010;

[num_stim, num_units]   = size(pop_spike_times);

% spikeCounts : num_stim x num_units x num_latencies
mean_spikeCounts             = nan(num_stim, length(LATENCIES));

% for each trial
for i = 1:size(pop_spike_times,1)
    
    filtered_st         = pop_spike_times(i,:);
    num_valid_units     = sum(cellfun(@(x) ~isempty(x),  filtered_st));
    for k = 1:length(LATENCIES)
        filtered_st_array = cell2mat(filtered_st(:));
        %if(~isnan(filtered_st))
            %filtered_st(isnan(filtered_st))                         = [];
            filtered_st_array(filtered_st_array > (ENDTIME   + LATENCIES(k)))   = [];
            filtered_st_array(filtered_st_array < (START_TIME + LATENCIES(k)))  = [];
            mean_spikeCounts(i,k)  = numel(filtered_st_array)./num_valid_units;
        %end
    end
    
end

% mean responses to every unique stimulus
uniq_cond           = unique(non_blank_stim_conditions); % original
%uniq_cond           = unique(non_blank_stim_conditions(isfinite(non_blank_stim_conditions))); % zbs addition
%uniq_cond=uniq_cond(uniq_cond~=0); % zbs addition
uniq_cond=uniq_cond(isfinite(uniq_cond));
num_uniq_cond       = length(uniq_cond);
mean_cond_resp      = nan(num_uniq_cond, length(LATENCIES));
for i = 1:num_uniq_cond
    cond_id             = uniq_cond(i);
    trials              = non_blank_stim_conditions == cond_id;
    mean_cond_resp(i, :)= nanmean(mean_spikeCounts(trials, :),1);
end

% Variance of mean responses, across population
varTuning = squeeze(var(mean_cond_resp, [] , 1));

[~, max_var_idx]    = max(nansum(varTuning,1));

response_latency    = LATENCIES(max_var_idx);
end