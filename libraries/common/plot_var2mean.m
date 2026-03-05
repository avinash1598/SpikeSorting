function plot_var2mean(exptStruct, sort_conditions)
% PLOT_VAR2MEAN plots the super-poisson relationship b/w the variance and
% mean spike counts across conditions.
% INPUTS:
% 'exptStruct': struct containing sorted spikes
% The following variables are used from 'naturalStruct'
% (1) 'unit_spike_times' : cell matrix that contains individual spike
% timestamps in the format of 'trials x spike times'.
% (2) 'stimulus_ID_list' : array of unique condition IDs (or stimulus IDs)
% associated to each stimulus presentation
% (3) 't0', 't1' : counting window (spike timestamps are anchored to 0)
if(~exist('sort_conditions', 'var'))
    sort_conditions = true;
end

fig_id = figure;
hold on;
max_mean    = 4000;
min_mean    = 0.01;

% counting window
t0          = 0  + exptStruct.responseLatency;
t1          = t0 + exptStruct.integrationPeriod;

[num_trials, num_units] = size(exptStruct.unit_spike_times);
conditions              = unique(exptStruct.stimulus_ID_list);

if(sort_conditions)
    for i = 1:num_units
        
        i_mu    = nan(length(conditions),1);
        i_var   = nan(length(conditions),1);
        for j = 1:length(conditions)
            cond_idx            = exptStruct.stimulus_ID_list == conditions(j);
            unit_spike_ts       = exptStruct.unit_spike_times(cond_idx, i);
            %         empties             = cellfun(@isempty, unit_spike_ts);
            %         unit_spike_ts(empties) = [];
            
            unit_spikeCounts    = cellfun(@(x) sum((x > t0) & (x < t1)), unit_spike_ts);
            i_mu(j)             = mean(unit_spikeCounts);
            i_var(j)            = var(unit_spikeCounts);
            
        end
        i_color     = [i/num_units, i/(num_units*1.5), 0];
        
        %         model_mu    = logspace(log10(min_mean), log10(max(i_mu)), 100);
        %         sigG2       = fittedParams(i,1);
        %
        %         if(sigG2 > -0.01)
        %             model_var   = model_mu + sigG2.*model_mu.^2;
        %             plot(model_mu, model_var, 'color', i_color, 'linewidth', 2);
        %         end
        
        scatter(i_mu, i_var, 50, i_color, 'filled', 'markeredgecolor', 'w');
        
    end
else
    for i = 1:num_units
        
        i_st            = exptStruct.unit_spike_times(:, i);
        %empties         = cellfun(@isempty, i_st);
        %i_st(empties)   = [];
        
        unit_spikeCounts    = cellfun(@(x) sum((x > t0) & (x < t1)), i_st);
        
        i_mu                = nanmean(unit_spikeCounts);
        i_var               = nanvar(unit_spikeCounts);
        
        i_color             = [i/num_units, i/(num_units*1.5), 0];
        
        %         model_mu    = logspace(log10(min_mean), log10(max(i_mu)), 100);
        %         sigG2       = fittedParams(i,1);
        %
        %         if(sigG2 > -0.01)
        %             model_var   = model_mu + sigG2.*model_mu.^2;
        %             plot(model_mu, model_var, 'color', i_color, 'linewidth', 2);
        %         end
        
        scatter(i_mu, i_var, 50, i_color, 'filled', 'markeredgecolor', 'w');
        
    end
    
end
axis equal;
x_range     = [min_mean, max_mean];
y_range     = x_range;
plot(x_range, y_range,'--k');

xlim(x_range);
ylim(y_range);

hold off;
%axis square;

formatFigure('mean (spikes)', ...
    'variance (spikes^2)', ...
    'Variance-to-mean',  ...
    true,true,18,18);

fig_filename = [exptStruct.monkey_ID,'_',exptStruct.cortical_area,'_' exptStruct.date, '_VAR2MEAN.eps'];
print(fig_id, fullfile('./', fig_filename),'-dpsc2');