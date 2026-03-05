function [exptStruct] = get_timeStamps_confidence_BasicChar_test6()%(exptStruct)
%decode timestamps from Plexon digital events.
load('/Volumes/share/users/Zoe/02152021_BC1.mat') % have saved everything up untill this point in this .mat


% 
% % % PLDAPS trial matrix
% load(exptStruct.trial_matrix_path, 'S');
% num_total_trials        = size(S.trialMatrix, 1);

% % module name
modName                 = S.modName;

% my states
START                   = S.(modName).states.START;
FP_ON                   = S.(modName).states.FP_ON;
FP_HOLD                 = S.(modName).states.FP_HOLD;
IMG_ON                  = S.(modName).states.IMG_ON;
IMG_OFF                 = S.(modName).states.IMG_OFF;
FP_OFF                  = S.(modName).states.FP_OFF;
TRIAL_COMPLETE          = S.(modName).states.TRIAL_COMPLETE;
BREAK_FIX               = S.(modName).states.BREAK_FIX;
if(BREAK_FIX < 0)
    BREAK_FIX           = 2^4 + BREAK_FIX;
end

num_images_per_trial    = S.(modName).NUM_IMAGES_TRIAL;
hold_diff = zeros(269,1);

% % PLDAPS timestamps
% PDS_exists              = false;
% if(exist(exptStruct.PLDAPS_file_path) == 2 ) % exist returns '2' for a file
%     PDS_exists              = true;
%     load(exptStruct.PLDAPS_file_path,'-mat'); % this loads 'PDS'
%     pldaps_stim_onsets  = cell(length(PDS.data), 1);
%     for i = 1:length(PDS.data)
%         pldaps_stim_onsets{i} = PDS.data{i}.confidence_basicchar.states.timestamps.IMG_ON;
%         pldaps_fp_hold{i} = PDS.data{i}.confidence_basicchar.states.timestamps.FP_HOLD;
%         hold_diff(i)= pldaps_stim_onsets{i}(1)-pldaps_fp_hold{i};
%     end
% else
%     pldaps_stim_onsets  = nan;
% end

    pldaps_stim_onsets  = cell(length(PDS.data), 1);
    for i = 1:length(PDS.data)
        pldaps_stim_onsets{i} = PDS.data{i}.confidence_basicchar.states.timestamps.IMG_ON;
        pldaps_fp_hold{i} = PDS.data{i}.confidence_basicchar.states.timestamps.FP_HOLD;
        hold_diff(i)= pldaps_stim_onsets{i}(1)-pldaps_fp_hold{i};
    end

% % PLEXON timestamps (strobed events)
 %STROBE_CHANNEL_ID           = 257;
%[nevs, tsevs, svStrobed]    = plx_event_ts(exptStruct.pl2_file_path, STROBE_CHANNEL_ID);


% my timestamps are labeled with this bit mask (refer to
% BasicCharacterization.sendDigitalEvent.m)
bit_mask                    = 2^(15-1);

myIndices                   = svStrobed > bit_mask;
myDigiEventsTS              = tsevs(myIndices);
myDigiEvents                = svStrobed(myIndices);
assert(length(myDigiEventsTS)==length(myDigiEvents),sprintf('\n number of events & timestamps don''t match! \n'));

% there are cases when strobe bits didn't reset to zero in a timely
% manner. This will lead to extra timestamps that occur within
% 1 millisecond. Let's ignore these events.
delta_ts                    = diff(myDigiEventsTS);
ignore_me                   = find(delta_ts < 0.001) + 1;
myDigiEventsTS(ignore_me)   = [];
myDigiEvents(ignore_me)     = [];

% digital events across entrie recording
bit_word                    = dec2bin(myDigiEvents - bit_mask);
bit_states                  = bin2dec(bit_word(:,end-3:end));
bit_trial_id                = bin2dec(bit_word(:,1:end-4));
bit_states_ts               = myDigiEventsTS;

% isolate digital events for this experiment
this_expt_idx               = (bit_states_ts > exptStruct.start_time) & (bit_states_ts < exptStruct.end_time);
bit_states                  = bit_states(this_expt_idx);
bit_trial_id                = bit_trial_id(this_expt_idx);
bit_states_ts               = bit_states_ts(this_expt_idx);

% exclude trials that have NaN results or a zero (ie did not engage) (typically caused by a pause)
nan_trials                              = find(abs(S.trialMatrix(:,end))~=1);
%nan_trials                              = find(isnan(S.trialMatrix(:,end)));
nan_trials_idx                        = ismember(bit_trial_id, nan_trials);
bit_states(nan_trials_idx)            = [];
bit_trial_id(nan_trials_idx)            = [];
bit_states_ts(nan_trials_idx)           = [];
num_timestamps                          = length(bit_states_ts);


stim_on_duration            = S.confidence_basicchar.states.duration.IMG_ON;
stim_off_duration           = S.confidence_basicchar.states.duration.IMG_OFF;

num_successful_trials       = 0;
num_breakfixations          = 0;

trial_outcomes              = S.trialMatrix(:,end);
%trial_index_presented       = find(~isnan(trial_outcomes)); 
%trial_index_presented       = find(abs(trial_outcomes)==1); % will also exclude no engagment
trial_index_presented = [];
ind1= abs(trial_outcomes)==1;
ind2 = hold_diff<.107;
trial_index_presented       = find(ind1 & ind2);%abs(trial_outcomes)==1 & hold_diff<.107 ); % will also exclude no engagment

num_trials_presented        = max(trial_index_presented);%numel(trial_index_presented);

prematurely_aborted         = ~(num_total_trials == num_trials_presented);


trial_matrix_images         = S.trialMatrix(:, S.trialMatrix_index.IMAGE_LIST_0: S.trialMatrix_index.IMAGE_LIST_1);
trial_matrix_contrast       = S.trialMatrix(:, S.trialMatrix_index.CONTRAST_IND_LIST_0: S.trialMatrix_index.CONTRAST_IND_LIST_1);
trial_matrix_ori            = S.trialMatrix(:, S.trialMatrix_index.ORIENTATION_IND_LIST_0: S.trialMatrix_index.ORIENTATION_IND_LIST_1);
trial_matrix_dispersion     = S.trialMatrix(:, S.trialMatrix_index.DISPERSION_IND_LIST_0: S.trialMatrix_index.DISPERSION_IND_LIST_1);
trial_matrix_iter           = S.trialMatrix(:, S.trialMatrix_index.STIM_ITER_LIST_0: S.trialMatrix_index.STIM_ITER_LIST_1);

plexon_images               = cell(num_total_trials, 1);
plexon_contrasts            = cell(num_total_trials, 1);
plexon_oris                 = cell(num_total_trials, 1);
plexon_noiseIters           = cell(num_total_trials, 1);

trial_img_onset_list        = cell(num_total_trials, 1);
trial_img_offset_list       = cell(num_total_trials, 1); %z
trial_saccade_onset_list    = nan(num_total_trials, 1);

fpon = cell(num_total_trials, 1);
fphold = cell(num_total_trials, 1);
IMG_ON_FP_HOLD_DIFF = cell(num_total_trials, 1);


pds_trial_idx               = [];
plexon_trial_idx            = [];
last_trial_idx              = 0;

plexon_stim_onsets          = cell(num_total_trials, 1);
plexon_trial_indices        = [];
i = 1;

did_buffer_overflow         = false;
buffer_max_value            = 2^10-1;
while i <= num_timestamps
    
    current_trial_id = bit_trial_id(i);
    if(did_buffer_overflow)
        current_trial_id = current_trial_id + 2^10;
    end
    if(current_trial_id == buffer_max_value && i > 1)
        did_buffer_overflow = true;
    end
    
    is_valid_trial  = ismember(current_trial_id,trial_index_presented);
    
    is_new_trial    = bit_states(i) == START;
    if(is_new_trial && is_valid_trial && current_trial_id > last_trial_idx)
        trial_states_idx    = [];
        
        j = i;
        while(current_trial_id <= num_trials_presented)
            if(bit_trial_id(j) == current_trial_id)
                
                if(bit_states(j) ~= TRIAL_COMPLETE && bit_states(j) ~= BREAK_FIX)
                    trial_states_idx = cat(1, trial_states_idx, j);   
                        
                elseif(bit_states(j) == TRIAL_COMPLETE || bit_states(j) == BREAK_FIX)
                    trial_states_idx = cat(1, trial_states_idx, j);
                    break;
                    
                else
                    error('UNKNOWN STATE! \n');
                end
                j = j + 1;
                
            elseif(bit_trial_id(j) ~= current_trial_id)
                
               % if(bit_states(j) == IMG_ID_INDICATOR)
                   % trial_states_idx    = cat(1, trial_states_idx, j);
                %else
                    error('Encountered undefined task state!\n');
               % end
                j = j + 1;
               
            end
            
        end
        
        k                   = 1;
        num_images_on       = 1;
        num_images_off      = 1;
        
        fp_on          = nan;
        fp_hold          = nan;
        
        start_time          = nan;
        img_onsets          = nan(1, num_images_per_trial);
        img_offsets         = nan(1, num_images_per_trial);
        trial_images     	= nan(1, num_images_per_trial);
        trial_contrasts     = nan(1, num_images_per_trial);
        trial_oris          = nan(1, num_images_per_trial);
        trial_noiseIters    = nan(1, num_images_per_trial);
        
        is_successful_trial = false;
        
        
        while(k <= length(trial_states_idx))
            
            switch bit_states(trial_states_idx(k))
                
                case START
                    start_time                  = bit_states_ts(trial_states_idx(k));
                    
                case FP_ON
                    % nothing
                    fpOn =  bit_states_ts(trial_states_idx(k));
                case FP_HOLD
                    % nothing
                    fpHold =  bit_states_ts(trial_states_idx(k));
                case IMG_ON
                    img_onsets(num_images_on)      = bit_states_ts(trial_states_idx(k));
                    num_images_on                  = num_images_on+1;
                case IMG_OFF
                    img_offsets(num_images_off)         = bit_states_ts(trial_states_idx(k));
                    trial_images(num_images_off)        = trial_matrix_images(current_trial_id,num_images_off);
                    trial_contrasts(num_images_off)     = trial_matrix_contrast(current_trial_id,num_images_off);
                    trial_oris(num_images_off)          = trial_matrix_ori(current_trial_id,num_images_off);
                    trial_noiseIters(num_images_off)    = trial_matrix_iter(current_trial_id,num_images_off);
                     
                    
                    
                     num_images_off                  = num_images_off+1;
                %case IMG_ID_INDICATOR
                 %   trial_images(num_images)    = bit_trial_id(trial_states_idx(k));
                   % num_images                  = num_images + 1;
                    
                case FP_OFF
                    % nothing
                    
                case BREAK_FIX
                    pds_trial_idx       = cat(1, pds_trial_idx,     current_trial_id);
                    plexon_trial_idx    = cat(1, plexon_trial_idx,  current_trial_id);
                    
                    last_trial_idx      = current_trial_id;
                    
                    num_breakfixations  = num_breakfixations + 1;
                    trial_saccade_onset_list(current_trial_id) = bit_states_ts(trial_states_idx(k));
                    is_successful_trial = false;
                    break;
                    
                case TRIAL_COMPLETE
                    pds_trial_idx       = cat(1, pds_trial_idx, current_trial_id);
                    plexon_trial_idx    = cat(1, plexon_trial_idx, current_trial_id);
                    
                    last_trial_idx      = current_trial_id;
                    
                    num_successful_trials = num_successful_trials + 1;
                    is_successful_trial = true;
                    break;
                    
                otherwise
                    keyboard
                    error('Unknown state!');
            end
            k = k + 1;
        end
        
        plexon_images{current_trial_id}         = trial_images;
        plexon_contrasts{current_trial_id}      = trial_contrasts;
        plexon_oris{current_trial_id}           = trial_oris;
        plexon_noiseIters{current_trial_id}     = trial_noiseIters;
        
        if((current_trial_id <= num_total_trials) && ~ismember(current_trial_id, plexon_trial_indices))
            valid_ind = isfinite(img_offsets);
            plexon_stim_onsets{current_trial_id}    = img_onsets(valid_ind) - start_time;
            trial_img_onset_list{current_trial_id}  = img_onsets(valid_ind);
            fpon{current_trial_id} = fpOn;
                        fphold{current_trial_id} = fpHold;
                        IMG_ON_FP_HOLD_DIFF{current_trial_id} =img_onsets(1)-fpHold;

          %  plexon_stim_onsets{current_trial_id}    = img_onsets - start_time;
           % trial_img_onset_list{current_trial_id}  = img_onsets;
           plexon_trial_indices                    = cat(1, plexon_trial_indices, current_trial_id);
            
        end
        
     
        assert(num_images_off <= (num_images_per_trial+1), sprintf('\n Mismatch in no. of images per trial!\n'));
        
        i = j + 1;
        
    else
        i = i + 1;
    end
    

end

stimulus_images     = [];

stimulus_contrasts  = [];
stimulus_oris       = [];
stimulus_noiseIters = [];

stimulus_onsets     = [];

trial_num           = [];
stimulus_num        = [];
full_valid          = [];

for i = 1:numel(trial_img_onset_list)
%     if i>numel(plexon_trial_indices)
%         keyboard
%     end
    trial_i = i;%plexon_trial_indices(i);
    i_saccade_time          = trial_saccade_onset_list(trial_i);
    i_img_onsets            = trial_img_onset_list{trial_i};
    
    i_trial_matrix_images   = trial_matrix_images(trial_i,:);
    i_plexon_images         = plexon_images{trial_i};
   
    i_plexon_contrasts      = plexon_contrasts{trial_i};
    i_plexon_oris           = plexon_oris{trial_i};
    i_plexon_noiseIters     = plexon_noiseIters{trial_i};
    
    comparable_elements     = isfinite(i_plexon_images);
    num_registered_images   = sum(comparable_elements);
    num_equal_elements      = sum(i_trial_matrix_images(comparable_elements) == i_plexon_images(comparable_elements));
    assert(num_equal_elements == num_registered_images, 'ERROR: Image ID''s b/w Plexon & PLDAPS do not match!');
    
    if(~isempty(i_img_onsets))
        %i_nans                          = snan(i_img_onsets); old version
        i_nans = isnan(i_plexon_images);
        %i_img_onsets(i_nans)            = [];
        i_plexon_images(i_nans)         = [];
        
        i_plexon_contrasts(i_nans)      = [];
        i_plexon_oris(i_nans)           = [];
        i_plexon_noiseIters(i_nans)     = [];
        
%         if(isfinite(i_saccade_time))
%             ignore                          = i_img_onsets > (i_saccade_time - 0.200);
%             i_img_onsets(ignore)            = [];
%             i_plexon_images(ignore)         = [];
%             
%             i_plexon_contrasts(ignore)      = [];
%             i_plexon_oris(ignore)           = [];
%             i_plexon_noiseIters(ignore)     = [];
%         end

        if numel(i_plexon_images) ~= numel(i_img_onsets)
            keyboard
        end
       assert(numel(i_plexon_images) == numel(i_img_onsets), 'ERROR: image onsets do not match up with no. of images');

        if(~isempty(i_img_onsets) && num_registered_images > 0)
            stimulus_onsets     = cat(1, stimulus_onsets, i_img_onsets');
            stimulus_images     = cat(1, stimulus_images, i_plexon_images');
            
            stimulus_contrasts   = cat(1, stimulus_contrasts, i_plexon_contrasts');
            stimulus_oris        = cat(1, stimulus_oris, i_plexon_oris');
            stimulus_noiseIters  = cat(1, stimulus_noiseIters, i_plexon_noiseIters');
            
            trial_num            = cat(1, trial_num, repmat(i, numel(i_img_onsets),1));
            stimulus_num         = cat(1,stimulus_num,(1:numel(i_img_onsets))');
            
            if numel(i_img_onsets)==num_images_per_trial 
                full_valid = cat(1,full_valid, ones(5,1));
            else
                 full_valid = cat(1,full_valid, zeros(numel(i_img_onsets),1));
            end
        end
        
    end
    
end

% if(prematurely_aborted) % come back to
%     plexon_trial_indices(end) = [];
%     assert(length(plexon_trial_indices) == (num_trials_presented-1), ...
%     sprintf('\n Mismatch in number of trials'));
% else
%     assert(length(plexon_trial_indices) == num_trials_presented, ...
%     sprintf('\n Mismatch in number of trials'));
% end

pds_isi      = [];
plx_isi      = [];
PDS_exists = 0;
suspect = [];
if(PDS_exists)
    pds_time_list   = [];
    plx_time_list   = [];
    
    for i = 1:size(pldaps_stim_onsets,1)%need actual number of trials num_trials_presented
        pds_times   = pldaps_stim_onsets{i};
        plx_times   = plexon_stim_onsets{i};
%         if i==22
%         keyboard
%         end
        % see if plexon timestamps match pldaps timestamps
        match_idx   = ~isnan(plx_times);
        plx_times   = plx_times(match_idx);
        if length(plx_times) ~= length(pds_times)
            suspect=cat(1,suspect,i);
        end
            pds_times   = pds_times(match_idx);
        if(~iscolumn(plx_times)), plx_times = plx_times'; end
        if(~iscolumn(pds_times)), pds_times = pds_times'; end
        
        plx_isi      = cat(1, plx_isi, diff(plx_times));
        pds_isi      = cat(1, pds_isi, diff(pds_times));
        
        plx_time_list   = cat(1, plx_time_list, plx_times);
        pds_time_list   = cat(1, pds_time_list, pds_times);
    end
end

% exptStruct.('stimulus_images')          = stimulus_images;
% exptStruct.('stimulus_onsets')          = stimulus_onsets;
% exptStruct.('stimulus_offsets')         = stimulus_onsets + stim_on_duration;
% 
% exptStruct.('stimulus_on_duration')     = stim_on_duration;
% exptStruct.('stimulus_off_duration')    = stim_off_duration;
% 
% exptStruct.('pldaps_stim_onsets')       = pldaps_stim_onsets;
% exptStruct.('plexon_stim_onsets')       = plexon_stim_onsets;
% exptStruct.('plx_isi')                  = plx_isi;
% exptStruct.('pds_isi')                  = pds_isi;


exptStruct.('stimulus_contrast')        = stimulus_contrasts;
exptStruct.('stimulus_ori')             = stimulus_oris;
exptStruct.('stimulus_dispersion')      = [];%stimulus_dispersion;
exptStruct.('stimulus_iter')            = stimulus_noiseIters;
exptStruct.('stimulus_num')             = stimulus_num;
exptStruct.('stimulus_images')          = stimulus_images; % number 1-161 which specifies unique stimulus type

exptStruct.('stimulus_onsets')          = stimulus_onsets;
exptStruct.('stimulus_offsets')         = stimulus_onsets + stim_on_duration;

exptStruct.('stimulus_on_duration')     = stim_on_duration;
exptStruct.('stimulus_off_duration')    = stim_off_duration;
exptStruct.('total_duration')           = exptStruct.end_time - exptStruct.start_time;

exptStruct.('pldaps_stim_onsets')       = pldaps_stim_onsets;
exptStruct.('plexon_stim_onsets')       = plexon_stim_onsets;

exptStruct.('trial_num')                = trial_num;
exptStruct.('full_valid')               = full_valid;

exptStruct.('trial_img_durration_list') = [];%trial_img_durration_list;

