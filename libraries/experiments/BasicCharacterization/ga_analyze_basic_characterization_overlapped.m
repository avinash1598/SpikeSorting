function ga_analyze_basic_characterization_overlapped(exptStructs, SAVE_TO_FILE)

if(~exist('SAVE_TO_FILE','var'))
    SAVE_TO_FILE = true;
end


MIN_NUM_REPS = 0;

num_expt    = numel(exptStructs);

MU  = cell(num_expt, 1);
VA  = cell(num_expt, 1);

for iexpt   = 1:num_expt
    % unique conditions of ori, sf, size
    uniq_ori    = unique(exptStructs(iexpt).trial_ori_list);
    uniq_sf     = unique(exptStructs(iexpt).trial_sf_list);
    uniq_size   = unique(exptStructs(iexpt).trial_size_list);
    
    % exclude NaN's ('unique()' treats each NaN as a unique value)
    uniq_ori(isnan(uniq_ori))   = [];
    uniq_sf(isnan(uniq_sf))     = [];
    uniq_size(isnan(uniq_size)) = [];
    
    
    [ori_mesh, sf_mesh, size_mesh] = meshgrid(uniq_ori, uniq_sf, uniq_size);
    uniq_cond   = [ori_mesh(:), sf_mesh(:), size_mesh(:)];
    
    num_uniq_cond           = numel(uniq_cond);
    [num_trials, num_units] = size(exptStructs(iexpt).stimulus_spikeCounts);
    
    mu_rates        = nan(numel(uniq_size), numel(uniq_sf), numel(uniq_ori), num_units);
    var_rates       = nan(numel(uniq_size), numel(uniq_sf), numel(uniq_ori), num_units);
    for i = 1:numel(uniq_size)
        for j = 1:numel(uniq_sf)
            for k = 1:numel(uniq_ori)
                
                cond_logical_idx = ...
                    (exptStructs(iexpt).trial_ori_list  == uniq_ori(k) & ...
                    exptStructs(iexpt).trial_sf_list   == uniq_sf(j)  & ...
                    exptStructs(iexpt).trial_size_list == uniq_size(i) );
                
                for u = 1:num_units
                    unit_rates          = exptStructs(iexpt).stimulus_spikeCounts(cond_logical_idx,u)./exptStructs(iexpt).trial_stim_durations(cond_logical_idx);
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
    is_good_unit    = exptStructs(iexpt).cluster_group(sorted_unit_idx) == GOOD_GROUP;
    % mu_rates    = mu_rates(:,:,:,sorted_unit_idx(1:NUM_UNITS_PLOT));
    % var_rates   = var_rates(:,:,:,sorted_unit_idx(1:NUM_UNITS_PLOT));
    mu_rates    = mu_rates(:,:,:, sorted_unit_idx);
    var_rates   = var_rates(:,:,:,sorted_unit_idx);
    
    MU{iexpt}   = mu_rates;
    VA{iexpt}   = var_rates;
end


fig_id  = figure('outerposition', [200, 200, 1800, 1200]);

%% panel 1: ori tuning
nrows       = 6;
ncols       = ceil(NUM_UNITS_PLOT/nrows);
unit_w      = (0.8 / ncols);
unit_h      = 0.8*(1 / nrows);
unit_idx    = 0;

lines     = {':', '-'};

for i = 1:nrows
    for j = 1:ncols
        unit_idx = unit_idx + 1;
        if(unit_idx < num_units)
            axes('position', [0.05 + (j-1)*unit_w, 0.1 + (nrows-i)*unit_h, 0.9*unit_w, 0.9*unit_h]);
            phyplot([], [], 'k-', ...
                'xticks', [0:90:360], 'xticklabels', sprintfc('%d', [0:90:360]), ...
                'yticks', [0, .5*sorted_mu_rates(unit_idx), 1.2*sorted_mu_rates(unit_idx)], 'linewidth', 1, 'width', 1, 'fontsize', 9);
            hold on;
            
            
            for k = 1:num_expt
            % small gratings
            if(is_good_unit(unit_idx))
                plot(uniq_ori, squeeze(MU{k}(small_idx, best_sf_idx, :, unit_idx)), 'color','b', 'linestyle', lines{k}, 'linewidth', 2, 'markersize',15);
                %verrorbar(uniq_ori, squeeze(MU{k}(small_idx, best_sf_idx, :, unit_idx)), squeeze(sqrt(VA{k}(small_idx, best_sf_idx, :, unit_idx))),'r');
            else
                plot(uniq_ori, squeeze(MU{k}(small_idx, best_sf_idx, :, unit_idx)), 'color','r', 'linestyle', lines{k}, 'linewidth', 2, 'markersize',15);
                %verrorbar(uniq_ori, squeeze(MU{k}(small_idx, best_sf_idx, :, unit_idx)), squeeze(sqrt(VA{k}(small_idx, best_sf_idx, :, unit_idx))),'r');
            end
            
            % large gratings
            plot(uniq_ori, squeeze(MU{k}(large_idx, best_sf_idx, :, unit_idx)), 'color', 'k', 'linestyle', lines{k}, 'linewidth', 2, 'markersize',15);
            %verrorbar(uniq_ori, squeeze(MU{k}(large_idx, best_sf_idx, :, unit_idx)), squeeze(sqrt(VA{k}(large_idx, best_sf_idx, :, unit_idx))),'k');
            
            end
            
            
            if(unit_idx == 1)
                ylabel('spike rate (ips)', 'fontsize', 14);
            end
            if(unit_idx == 16)
                xlabel('orientation (deg)', 'fontsize', 14');
            end
        end
    end
    
end




if(SAVE_TO_FILE)
    % add libraries & get folder locations to reach database
    [general_anal_folder, electrodMap_folder, configFile_folder, sorted_data_folder] = ga_add_libraries();
    
    set(fig_id, 'PaperSize', [20 12]);
    filename    = sprintf('%s_%s_%s_%s.pdf',exptStructs(iexpt).subject,exptStructs(iexpt).date,'V1','Basic_Char');
    print(fig_id, fullfile(sorted_data_folder, filename), '-dpdf', '-r0');
end