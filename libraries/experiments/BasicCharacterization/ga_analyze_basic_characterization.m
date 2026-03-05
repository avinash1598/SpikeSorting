function ga_analyze_basic_characterization(exptStruct, SAVE_TO_FILE)

if(~exist('SAVE_TO_FILE','var'))
    SAVE_TO_FILE = true;
end

if(~exist('exptStruct', 'var') || ~isstruct(exptStruct) )
    % add libraries & get folder locations to reach database
    [general_anal_folder, electrodMap_folder, configFile_folder, sorted_data_folder] = ga_add_libraries();

    % select 'exptStruct': this struct contains everything about the experiment
    [expt_filename, expt_folder, ~] = ...
        uigetfile({'*.mat','All Files (*.*)'}, 'Select exptStruct file', sorted_data_folder, 'MultiSelect', 'off');
    [expt_filepath, filename,ext]   = fileparts(expt_filename);
    load(fullfile(expt_folder, expt_filename), 'exptStruct');
end

MIN_NUM_REPS = 0; 

% unique conditions of ori, sf, size
uniq_ori    = unique(exptStruct.trial_ori_list);
uniq_sf     = unique(exptStruct.trial_sf_list);
uniq_size   = unique(exptStruct.trial_size_list);

% exclude NaN's ('unique()' treats each NaN as a unique value)
uniq_ori(isnan(uniq_ori))   = [];
uniq_sf(isnan(uniq_sf))     = [];
uniq_size(isnan(uniq_size)) = [];


[ori_mesh, sf_mesh, size_mesh] = meshgrid(uniq_ori, uniq_sf, uniq_size);
uniq_cond   = [ori_mesh(:), sf_mesh(:), size_mesh(:)];

num_uniq_cond           = numel(uniq_cond);
[num_trials, num_units] = size(exptStruct.stimulus_spikeCounts);

mu_rates        = nan(numel(uniq_size), numel(uniq_sf), numel(uniq_ori), num_units);
var_rates       = nan(numel(uniq_size), numel(uniq_sf), numel(uniq_ori), num_units);
for i = 1:numel(uniq_size)
    for j = 1:numel(uniq_sf)
        for k = 1:numel(uniq_ori)
            
            cond_logical_idx = ...
                (exptStruct.trial_ori_list  == uniq_ori(k) & ...
                 exptStruct.trial_sf_list   == uniq_sf(j)  & ...
                 exptStruct.trial_size_list == uniq_size(i) );
             
             for u = 1:num_units
                 unit_rates          = exptStruct.stimulus_spikeCounts(cond_logical_idx,u)./exptStruct.trial_stim_durations(cond_logical_idx);
                 if(sum(~isnan(unit_rates)) > MIN_NUM_REPS)
                    mu_rates(i,j,k,u)   = nanmean(unit_rates);
                    var_rates(i,j,k,u)  = nanvar(unit_rates);
                 end
             end
        end
        
    end
    
end

% using a single SF & 2 sizes
best_sf_idx     = 1;
small_idx       = 1;
large_idx       = 2;

% plot top 20 units
NUM_UNITS_PLOT = num_units;
mu_rates_units =reshape(mu_rates, [size(mu_rates,1)*size(mu_rates,2)*size(mu_rates,3),size(mu_rates,4)]);
%tmp = squeeze(nanmax(nanmax(mu_rates(:,:,:,:),[],1),[],3));
tmp = squeeze(nanmax(mu_rates_units,[], 1));
%[sorted_mu_rates, sorted_unit_idx] = sort(tmp, 'descend');
% no sorting-by-firing rate
sorted_mu_rates = tmp + 1; % prevent zero rates
sorted_unit_idx = 1:numel(tmp);

GOOD_GROUP      = 2;
MUA_GROUP       = 1;
is_good_unit    = exptStruct.cluster_group(sorted_unit_idx) == GOOD_GROUP;
% mu_rates    = mu_rates(:,:,:,sorted_unit_idx(1:NUM_UNITS_PLOT));
% var_rates   = var_rates(:,:,:,sorted_unit_idx(1:NUM_UNITS_PLOT));
mu_rates    = mu_rates(:,:,:, sorted_unit_idx);
var_rates   = var_rates(:,:,:,sorted_unit_idx);

fig_id  = figure('outerposition', [200, 200, 1800, 1200]);

%% panel 1: ori tuning
nrows       = 6; 
ncols       = ceil(NUM_UNITS_PLOT/nrows);
unit_w      = 0.8 * (0.8 / ncols);
unit_h      = 0.8 * (1 / nrows);
unit_idx    = 0;


for i = 1:nrows
    for j = 1:ncols
        unit_idx = unit_idx + 1;
        if(unit_idx < num_units)
            axes('position', [0.05 + (j-1)*unit_w, 0.1 + (nrows-i)*unit_h, 0.9*unit_w, 0.9*unit_h]);
            phyplot([], [], 'k-', ...
                'xticks', [0:90:360], 'xticklabels', sprintfc('%d', [0:90:360]), ...
                'yticks', [0, .5*sorted_mu_rates(unit_idx), 1.2*sorted_mu_rates(unit_idx)], 'linewidth', 1, 'width', 1, 'fontsize', 9);
            hold on;
%             phyplot([], [], 'k-', ...
%                 'xticks', [0:90:360], 'xticklabels', sprintfc('%d', [0:90:360]), ...
%                 'linewidth', 1, 'width', 1, 'fontsize', 9);
            hold on;
            
            
            % small gratings
            if(is_good_unit(unit_idx))
                plot(uniq_ori, squeeze(mu_rates(small_idx, best_sf_idx, :, unit_idx)), 'b.-', 'linewidth', 2, 'markersize',15);
                verrorbar(uniq_ori, squeeze(mu_rates(small_idx, best_sf_idx, :, unit_idx)), squeeze(sqrt(var_rates(small_idx, best_sf_idx, :, unit_idx))),'r');
            else
                plot(uniq_ori, squeeze(mu_rates(small_idx, best_sf_idx, :, unit_idx)), 'r.-', 'linewidth', 2, 'markersize',15);
                verrorbar(uniq_ori, squeeze(mu_rates(small_idx, best_sf_idx, :, unit_idx)), squeeze(sqrt(var_rates(small_idx, best_sf_idx, :, unit_idx))),'r');
            end
            
            % large gratings
            plot(uniq_ori, squeeze(mu_rates(large_idx, best_sf_idx, :, unit_idx)), 'k.-', 'linewidth', 2, 'markersize',15);
            verrorbar(uniq_ori, squeeze(mu_rates(large_idx, best_sf_idx, :, unit_idx)), squeeze(sqrt(var_rates(large_idx, best_sf_idx, :, unit_idx))),'k');
        
            
            
            if(unit_idx == 1)
                ylabel('spike rate (ips)', 'fontsize', 14);
            end
            if(unit_idx == 16)
                xlabel('orientation (deg)', 'fontsize', 14');
            end
        end
    end

end


%% panel 2:PSTH
bin_size_sec        = 0.010; % 10 ms
stim_onset_t        = 0;
edge_0              = stim_onset_t - exptStruct.PRE_STIM_INTERVAL;
edge_1              = stim_onset_t + exptStruct.stimulus_on_duration + exptStruct.POST_STIM_INTERVAL;
resp_edges          = edge_0 : bin_size_sec : edge_1;
num_bins            = length(resp_edges)-1;

large_psth  = nan(num_units, num_bins);
large_st    = exptStruct.unit_spike_times(exptStruct.trial_size_list == uniq_size(large_idx),sorted_unit_idx(1:NUM_UNITS_PLOT));

small_psth  = nan(num_units, num_bins);
small_st    = exptStruct.unit_spike_times(exptStruct.trial_size_list == uniq_size(small_idx),sorted_unit_idx(1:NUM_UNITS_PLOT));

for i = 1:NUM_UNITS_PLOT
    unit_large_st = large_st(:,i);
    y = cellfun(@isempty, unit_large_st);
    unit_large_st(y) = [];
    valid_trials = cellfun(@(x) ~isnan(x(1)), unit_large_st);
    num_valid_trials = sum(valid_trials);
    
    large_psth(i,:) = (1/bin_size_sec) * histcounts(cell2mat(unit_large_st), resp_edges) ./ num_valid_trials;
    
    
    unit_small_st = small_st(:,i);
    y = cellfun(@isempty, unit_small_st);
    unit_small_st(y) = [];
    valid_trials = cellfun(@(x) ~isnan(x(1)), unit_small_st);
    num_valid_trials = sum(valid_trials);
    
    small_psth(i,:) = (1/bin_size_sec) * histcounts(cell2mat(unit_small_st), resp_edges) ./ num_valid_trials;

end
axes('position', [0.76, 0.5, 1.4*unit_w, 1.4*unit_h]);
axisHandle=phyplot([], [], 'k-', ...
    'xticks', [0, 1, edge_1], ...
    'yticks', [0, 100], 'linewidth', 1, 'width', 1, 'fontsize', 12);       
hold on;
l(1) = plot(resp_edges(1:end-1), nanmean(large_psth,1), 'k-','linewidth',5);
l(2) = plot(resp_edges(1:end-1), nanmean(small_psth,1), 'r-','linewidth',2);
lstr{1}  = sprintf('15^o diameter');
lstr{2}  = sprintf('4^o diameter');
legend(l,lstr, 'fontsize',14);
title('PSTH');
xlabel('time(s)','fontsize', 14);
ylabel('spike rate (ips)','fontsize', 14);

%% panel 3: var2mean
max_mean    = 4000;
min_mean    = 0.01;
axes('position', [0.78, 0.1, 1.2*unit_w, 1.2*unit_h]);
% axisHandle=phyplot([], [], 'k-', ...
%     'xticks', [log(min_mean), log(max_mean)], 'xticklabels', sprintfc('%d', [min_mean, max_mean]), ...
%     'yticks', [log(min_mean), log(max_mean)], 'linewidth', 1, 'width', 1, 'fontsize', 12);       
hold on;
mu_counts   = nan(num_units*numel(uniq_ori), 2);
var_counts  = nan(num_units*numel(uniq_ori), 2);
idx = 0;
for i = 1:num_units

    for j = 1:numel(uniq_ori)
        
        large_oris  = (exptStruct.trial_size_list == uniq_size(large_idx)) & (exptStruct.trial_ori_list == uniq_ori(j));
        small_oris  = (exptStruct.trial_size_list == uniq_size(small_idx)) & (exptStruct.trial_ori_list == uniq_ori(j));

        large_counts    = exptStruct.stimulus_spikeCounts(large_oris, i);
        small_counts    = exptStruct.stimulus_spikeCounts(small_oris, i);
    
        idx = idx + 1;
        if(numel(large_counts) > MIN_NUM_REPS)
            mu_counts(idx, large_idx)   = nanmean(large_counts);
            var_counts(idx, large_idx)  = nanvar(large_counts);
        end
        
        if(numel(small_counts) > MIN_NUM_REPS)
            mu_counts(idx, small_idx)   = nanmean(small_counts);
            var_counts(idx, small_idx)  = nanvar(small_counts);
        end
    end
    
end
scatter(mu_counts(:,large_idx), var_counts(:,large_idx), 50, 'k', 'filled', 'markeredgecolor', 'w');
scatter(mu_counts(:,small_idx), var_counts(:,small_idx), 15, 'r', 'filled', 'markeredgecolor', 'w');
% for i = 1:num_units
%     i_mu_large    = (mu_rates(large_idx,:,:,i));
%     i_var_large   = (var_rates(large_idx,:,:,i));
%     scatter(i_mu_large(:), i_var_large(:), 50, 'k', 'filled', 'markeredgecolor', 'w');
%     %loglog(i_mu_large(:), i_var_large(:), '.','markersize', 20,'color', 'k');%, 'markeredgecolor', 'w');
%     
%     i_mu_small    = (mu_rates(small_idx,:,:,i));
%     i_var_small   = (var_rates(small_idx,:,:,i));
%     scatter(i_mu_small(:), i_var_small(:), 15, 'r', 'filled', 'markeredgecolor', 'w');
%     %loglog(i_mu_small(:), i_var_small(:),'.', 'markersize',10, 'color','r');%, 'markeredgecolor', 'w');
% end
%plot([log(min_mean), log(max_mean)], [log(min_mean), log(max_mean)],'--b');
plot([min_mean, max_mean], [min_mean, max_mean],'--b');

% set(axisHandle,'xscale','log');
% set(axisHandle,'yscale','log');
formatFigure('mean (spikes)', ...
    'variance (spikes^2)', ...
    'Variance-to-mean',  ...
    true,true,14,14);
x_range     = [min_mean, max_mean];
y_range     = x_range;
xlim(x_range);
ylim(y_range);
axis square;

if(SAVE_TO_FILE)
    % add libraries & get folder locations to reach database
    [general_anal_folder, electrodMap_folder, configFile_folder, sorted_data_folder] = ga_add_libraries();

    set(fig_id, 'PaperSize', [20 12]);
    filename    = sprintf('%s_%s_%s_%s.pdf',exptStruct.subject,exptStruct.date,exptStruct.visual_area,exptStruct.experiment_name);
    print(fig_id, fullfile(sorted_data_folder, filename), '-dpdf', '-r0');
end