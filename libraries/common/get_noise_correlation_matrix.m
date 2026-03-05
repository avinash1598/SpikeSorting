function [CovMatrix, CorrMatrix] = get_noise_correlation_matrix(exptStruct, sampleSizeThreshold, valid_units)
% residual noise correlation (z-scored), assuming missing data
% YOON: For now (Jan 2018), I'm just going to ignore missing data, and will
% only calculate covariance for sufficient samples (N > threshold amount). 
% A more robust way to do this is to compute the ML mean and
% covariance matrix. An iterative algorithm would be required, such as
% expectation maximization (EM). To be continued...

if ~exist('sampleSizeThreshold', 'var')
    sampleSizeThreshold = 10;
end

if ~exist('valid_units', 'var')
    valid_units         = 1:size(exptStruct.stimulus_spikeCounts, 2);
end

% condition ID associated to each trial (pass)
trial_cond_id           = exptStruct.cond_id;
uniq_cond_id            = unique(trial_cond_id);
num_uniq_cond           = numel(uniq_cond_id);

% spike counts asssociated to each trial 
trial_resp              = exptStruct.stimulus_spikeCounts(:,valid_units);
[num_trials, num_units] = size(trial_resp);

% z-score each trial's response (each row is an observation, and each
% column a variable)
z_scored_residuals      = nan(num_trials, num_units); 


for i = 1:num_units
    unit_trial_resp     = trial_resp(:, i);
    unit_z_score        = [];
    
    for j = 1:num_uniq_cond
        
        cond_trials_idx = trial_cond_id == uniq_cond_id(j);
        cond_resp       = unit_trial_resp(cond_trials_idx);
        cond_mean       = nanmean(cond_resp);
        cond_sd         = nanstd(cond_resp);
        residuals       = cond_resp - cond_mean;
        z_scores        = residuals ./ cond_sd;
        if(~iscolumn(z_scores))
            z_scores  = z_scores';
        end
        unit_z_score   = cat(1, unit_z_score, z_scores);
        
    end
    z_scored_residuals(1:numel(unit_z_score),i) = unit_z_score;
end

%sampleSizeThreshold = 100;
[CovMatrix, CorrMatrix] = cov_missing_data(z_scored_residuals, sampleSizeThreshold);

end

