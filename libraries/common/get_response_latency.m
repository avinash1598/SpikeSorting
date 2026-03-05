function response_latency = get_response_latency(non_blank_stim_conditions, pop_spike_times)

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
spikeCounts             = nan([size(pop_spike_times), length(LATENCIES)]);

% for each trial
for i = 1:size(pop_spike_times,1)
    
    % for each unit
    for j = 1:size(pop_spike_times,2)
        
        for k = 1:length(LATENCIES)
            filtered_st         = pop_spike_times{i,j};
            if(~isnan(filtered_st))
                %filtered_st(isnan(filtered_st))                         = [];
                filtered_st(filtered_st > (ENDTIME   + LATENCIES(k)))   = [];
                filtered_st(filtered_st < (START_TIME + LATENCIES(k)))   = [];
                spikeCounts(i,j,k)  = numel(filtered_st);
            end
        end
    end
end

% mean responses to every unique stimulus
uniq_cond       = unique(non_blank_stim_conditions(isfinite(non_blank_stim_conditions)));
num_uniq_cond   = length(uniq_cond);
mean_resp       = nan(num_uniq_cond, num_units, length(LATENCIES));
for i = 1:num_uniq_cond
    cond_id         = uniq_cond(i);
    trials          = non_blank_stim_conditions == cond_id;
    for j = 1:num_units
        mean_resp(i, j, :) = nanmean(spikeCounts(trials, j, :),1);
    end
end

% Variance of mean responses, across population
varTuning = nan(num_units, length(LATENCIES));
for j = 1:num_units
   i_var = squeeze(var(mean_resp(:, j, :), [] , 1));

    varTuning(j, :) = i_var;
end
[~, max_var_idx]    = max(nansum(varTuning,1));

response_latency    = LATENCIES(max_var_idx);
 
end 