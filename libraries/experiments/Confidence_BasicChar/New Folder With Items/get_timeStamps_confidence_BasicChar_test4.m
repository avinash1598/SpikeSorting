function [exptStruct] = get_timeStamps_confidence_BasicChar_test4()%(exptStruct)
% % decode timestamps from Plexon digital events.
%
% % % PLDAPS trial matrix
%  load(exptStruct.trial_matrix_path, 'S');
% num_total_trials        = size(S.trialMatrix, 1);
% %
% % module name
% modName                 = S.modName;
%
% % my states
% START                   = S.(modName).states.START;
% FP_ON                   = S.(modName).states.FP_ON;
% FP_HOLD                 = S.(modName).states.FP_HOLD;
% IMG_ON                  = S.(modName).states.IMG_ON;
% IMG_OFF                 = S.(modName).states.IMG_OFF;
% FP_OFF                  = S.(modName).states.FP_OFF;
% TRIAL_COMPLETE          = S.(modName).states.TRIAL_COMPLETE;
% BREAK_FIX               = S.(modName).states.BREAK_FIX;
% if(BREAK_FIX < 0)
%     BREAK_FIX           = 2^4 + BREAK_FIX;
% end
% %IMG_ID_INDICATOR        =  0;
% num_images_per_trial    = S.(modName).NUM_IMAGES_TRIAL;
%
% % PLDAPS timestamps
%
% PDS_exists              = false;
% if(exist(exptStruct.PLDAPS_file_path) == 2 ) % exist returns '2' for a file
%     PDS_exists              = true;
%     load(exptStruct.PLDAPS_file_path,'-mat'); % this loads 'PDS'
%     pldaps_stim_onsets  = cell(length(PDS.data), 1);
%     for i = 1:length(PDS.data)
%         pldaps_stim_onsets{i} = PDS.data{i}.confidence_basicchar.states.timestamps.IMG_ON;
%     end
% else
%     pldaps_stim_onsets  = nan;
% end
%
% % PDS_exists              = false;
% % if(exist(exptStruct.PLDAPS_file_path) == 2 ) % exist returns '2' for a file
% %     PDS_exists              = true;
% % load(exptStruct.PLDAPS_file_path,'-mat'); % this loads 'PDS'
% %     pldaps_stim_onsets  = cell(length(PDS.data), 1);
% %     for i = 1:length(PDS.data)
% %         pldaps_stim_onsets{i} = PDS.data{i}.confidence_basicchar.states.timestamps.IMG_ON;
% %     end
% % else
% %     pldaps_stim_onsets  = nan;
% % end
% %
% % % % PLDAPS timestamps
% % % pldaps_stim_onsets  = cell(length(PDS.data), 1);
% % % pldaps_stim_offsets  = cell(length(PDS.data), 1);
% % %
% % % for i = 1:length(PDS.data)
% % %     pldaps_stim_offsets{i}      = PDS.data{i}.confidence_basicchar.states.timestamps.IMG_OFF;
% % %     valid_ind                   = isfinite( pldaps_stim_offsets{i}); % only look at compleated subtrials
% % %     pldaps_stim_onsets{i}       = PDS.data{i}.confidence_basicchar.states.timestamps.IMG_ON(valid_ind);
% % % end
% % %
% % % PLEXON timestamps (strobed events)
%  STROBE_CHANNEL_ID           = 257;
% [nevs, tsevs, svStrobed]    = plx_event_ts(exptStruct.pl2_file_path, STROBE_CHANNEL_ID);

%clear all
load('/Volumes/share/users/Zoe/02152021_BC1.mat') % have saved everything up untill this point in this .mat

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
bit_trial_id                = bin2dec(bit_word(:,1:end-4));
bit_trial_states            = bin2dec(bit_word(:,end-3:end));
bit_trial_states_ts         = myDigiEventsTS;


% isolate digital events for this experiment
this_expt_idx               = (bit_trial_states_ts > exptStruct.start_time) & (bit_trial_states_ts < exptStruct.end_time);
bit_trial_id                = bit_trial_id(this_expt_idx);
bit_trial_states            = bit_trial_states(this_expt_idx);
bit_trial_states_ts         = bit_trial_states_ts(this_expt_idx);


% exclude trials that have NaN results (typically caused by a pause)
nan_trials                              = find(isnan(S.trialMatrix(:,end)));
nan_trials_index                        = ismember(bit_trial_id, nan_trials);
bit_trial_id(nan_trials_index)          = [];
bit_trial_states(nan_trials_index)      = [];
bit_trial_states_ts(nan_trials_index)   = [];
num_timestamps                          = length(bit_trial_states_ts);

% list of stim conditions for each trial
stimulus_contrast   = []; % to save stimulus info
stimulus_ori        = [];
stimulus_dispersion = [];
stimulus_iter       = [];
stimulus_images     = []; % unique stimulus number

%% added by me
% i=1;
% for state = [0 1 2 4 5 6 7]
%     
%     follow{i} = unique(bit_trial_states(find(bit_trial_states(1:end-1)==(state))+1));
% i=i+1;
% end

img_trial_num               = []; % saving these may help??
img_num                     = [];
img_onset_save              = [];

img_offset_save             = [];
img_trial_num_off           = []; % saving these may help??
img_num_off                 = [];

stimulus_onsets     = [];
stimulus_num        = [];
trial_num           = [];
full_valid          = [];
odd_behavior        = [];% save trial number where odd behavior happened


%%
stim_on_duration            = S.confidence_basicchar.states.duration.IMG_ON;
stim_off_duration           = S.confidence_basicchar.states.duration.IMG_OFF;

num_successful_trials       = 0;
num_breakfixations          = 0;

trial_outcomes              = S.trialMatrix(:,end);
trial_index_presented  = find(abs(trial_outcomes)==1);
%trial_index_presented       = find(~isnan(trial_outcomes));
num_trials_presented        = max(trial_index_presented);%numel(trial_index_presented);
%prematurely_aborted         = ~(num_total_trials == num_trials_presented);

%% get relavent stimulus info from trial matrix:
trial_matrix_images         = S.trialMatrix(:, S.trialMatrix_index.IMAGE_LIST_0: S.trialMatrix_index.IMAGE_LIST_1);
trial_matrix_contrast       = S.trialMatrix(:, S.trialMatrix_index.CONTRAST_IND_LIST_0: S.trialMatrix_index.CONTRAST_IND_LIST_1);
trial_matrix_ori            = S.trialMatrix(:, S.trialMatrix_index.ORIENTATION_IND_LIST_0: S.trialMatrix_index.ORIENTATION_IND_LIST_1);
trial_matrix_dispersion     = S.trialMatrix(:, S.trialMatrix_index.DISPERSION_IND_LIST_0: S.trialMatrix_index.DISPERSION_IND_LIST_1);
trial_matrix_iter           = S.trialMatrix(:, S.trialMatrix_index.STIM_ITER_LIST_0: S.trialMatrix_index.STIM_ITER_LIST_1);

plexon_images               = cell(num_total_trials, 1 );

trial_img_onset_list        = cell(num_total_trials, 1 );
trial_img_offset_list       = cell(num_total_trials, 1);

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
    
    is_new_trial    = bit_trial_states(i) == START;
    
    if(is_new_trial && is_valid_trial && current_trial_id > last_trial_idx)
        trial_states_idx    = [];
        
        j = i;
        while(current_trial_id <= num_trials_presented)
            %             if j== num_timestamps % added 3-3-21
            %                break;
            %             end
            if(bit_trial_id(j) == current_trial_id)
                
                if(bit_trial_states(j) ~= TRIAL_COMPLETE && bit_trial_states(j) ~= BREAK_FIX)
                    trial_states_idx = cat(1, trial_states_idx, j);
                    
                elseif(bit_trial_states(j) == TRIAL_COMPLETE || bit_trial_states(j) == BREAK_FIX)
                    trial_states_idx = cat(1, trial_states_idx, j);
                    
                    break;
                    
                else
                    error('UNKNOWN STATE! \n');
                end
                j = j + 1;
                
            elseif(bit_trial_id(j) ~= current_trial_id)
                keyboard
                % if(bit_trial_states(j) == IMG_ID_INDICATOR)
                %    trial_states_idx    = cat(1, trial_states_idx, j);
                %else
                %keyboard
                % error('Encountered undefined task state!\n');
                % break;
                %end
                % j = j + 1;
                if( bit_trial_states(j) ~= START)
                    j = j + 1;
                else
                    break;
                end
                
            end
            
        end
        
        k                   = 1;
        num_images          = 1;
        num_images_off      = 1;
        start_time          = nan;
        img_onsets          = nan(1, num_images_per_trial);
        trial_images     	= nan(1, num_images_per_trial);
        img_offsets         = nan(1, num_images_per_trial);
        
        is_successful_trial = false;
        
        saveTrialState{current_trial_id}=bit_trial_states(trial_states_idx);
        
        
        while(k <= length(trial_states_idx))
            
            switch bit_trial_states(trial_states_idx(k))
                
                case START
                    start_time                  = bit_trial_states_ts(trial_states_idx(k));
                    
                case FP_ON
                    % nothing
                    
                case FP_HOLD
                    % nothing
                    
                case IMG_ON
                    img_onsets(num_images)      = bit_trial_states_ts(trial_states_idx(k));
                    img_onset_save              = cat(1,img_onset_save,bit_trial_states_ts(trial_states_idx(k)));
                    img_trial_num               = cat(1,img_trial_num,bit_trial_id(trial_states_idx(k))); % saving these may help??
                    img_num                     = cat(1,img_num,num_images);
                    num_images                  = num_images + 1;
                case IMG_OFF
                    img_offsets(num_images_off) = bit_trial_states_ts(trial_states_idx(k));
                    img_offset_save             = cat(1,img_offset_save,bit_trial_states_ts(trial_states_idx(k)));
                    img_trial_num_off           = cat(1,img_trial_num_off,bit_trial_id(trial_states_idx(k))); % saving these may help??
                    img_num_off                 = cat(1,img_num_off,num_images_off);
                    num_images_off              = num_images_off+1; % save this
                    
                case FP_OFF
                    % nothing
                    
                case BREAK_FIX
                    pds_trial_idx       = cat(1, pds_trial_idx,     current_trial_id);
                    plexon_trial_idx    = cat(1, plexon_trial_idx,  current_trial_id);
                    
                    last_trial_idx      = current_trial_id;
                    
                    num_breakfixations  = num_breakfixations + 1;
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
                    error('Unknown state!');
            end
            k = k + 1;
            
        end
        
        
        if((current_trial_id <= num_total_trials) && ~ismember(current_trial_id, plexon_trial_indices))
            valid_ind =[];
            valid_ind                                       = isfinite(img_offsets);% is valid if there is an offset
            
            
            plexon_stim_onsets{current_trial_id}            = img_onsets(valid_ind) ;%- start_time;% change made
            trial_img_onset_list{current_trial_id}          = img_onsets(valid_ind);
            trial_img_offset_list{current_trial_id}         = img_offsets(valid_ind);
            
            trial_img_durration_list{current_trial_id}      = img_offsets(valid_ind) - img_onsets(valid_ind);
            
            plexon_trial_indices                            = cat(1, plexon_trial_indices, current_trial_id);
            
            
            i_trial_matrix_images           = trial_matrix_images(current_trial_id,valid_ind);
            i_trial_matrix_contrast         = trial_matrix_contrast(current_trial_id,valid_ind);
            i_trial_matrix_ori              = trial_matrix_ori(current_trial_id,valid_ind);
            i_trial_matrix_dispersion       = trial_matrix_dispersion(current_trial_id,valid_ind);
            i_trial_matrix_iter             = trial_matrix_iter(current_trial_id,valid_ind);
            
            
            
            if ~isempty(plexon_stim_onsets{current_trial_id}) % if a valid image onset occured
                stimulus_onsets             = cat(1, stimulus_onsets, plexon_stim_onsets{current_trial_id}');
                
                stimulus_images             = cat(1, stimulus_images, i_trial_matrix_images');
                
                stimulus_contrast           = cat(1, stimulus_contrast, i_trial_matrix_contrast');
                stimulus_ori                = cat(1, stimulus_ori, i_trial_matrix_ori');
                stimulus_dispersion         = cat(1, stimulus_dispersion, i_trial_matrix_dispersion');
                stimulus_iter               = cat(1, stimulus_iter, i_trial_matrix_iter');
                
                stimulus_num                 = cat(1, stimulus_num, find(valid_ind)'); % indicate which presentation
                
                trial_num                 = cat(1, trial_num, repmat(current_trial_id,sum(valid_ind),1));
                
                if sum(valid_ind)==5
                    full_valid = cat(1,full_valid,ones(5,1));
                else
                    full_valid= cat(1,full_valid,zeros(sum(valid_ind),1));
                end
            end
            
        end
        
        
        assert(num_images <= (num_images_per_trial+1), sprintf('\n Mismatch in no. of images per trial!\n'));
        
        i = j + 1;
        
    else
        i = i + 1;
    end
    
    
end

% Come back to this code and get working (2/21)
% pds_isi      = [];
% plx_isi      = [];
% if(PDS_exists)
%     pds_time_list   = [];
%     plx_time_list   = [];
%
%     for i = 1:numel(plexon_trial_indices)%num_trials_presented
%         pds_times   = pldaps_stim_onsets{i};
%         plx_times   = plexon_stim_onsets{i};
%
%         % see if plexon timestamps match pldaps timestamps
%         match_idx   = ~isnan(plx_times);
%         plx_times   = plx_times(match_idx);
%         pds_times   = pds_times(match_idx);
%         if(~iscolumn(plx_times)), plx_times = plx_times'; end
%         if(~iscolumn(pds_times)), pds_times = pds_times'; end
%
%         plx_isi      = cat(1, plx_isi, diff(plx_times));
%         pds_isi      = cat(1, pds_isi, diff(pds_times));
%
%         plx_time_list   = cat(1, plx_time_list, plx_times);
%         pds_time_list   = cat(1, pds_time_list, pds_times);
%     end
% end
%
% To save:

exptStruct.('stimulus_contrast')        = stimulus_contrast;
exptStruct.('stimulus_ori')             = stimulus_ori;
exptStruct.('stimulus_dispersion')      = stimulus_dispersion;
exptStruct.('stimulus_iter')            = stimulus_iter;
exptStruct.('stimulus_num')             = stimulus_num;
exptStruct.('stimulus_images')          = stimulus_images; % number 1-161 which specifies unique stimulus type

exptStruct.('stimulus_onsets')          = stimulus_onsets;
exptStruct.('stimulus_offsets')         = stimulus_onsets + stim_on_duration;

exptStruct.('stimulus_on_duration')     = stim_on_duration;
exptStruct.('stimulus_off_duration')    = stim_off_duration;
exptStruct.('total_duration')           = exptStruct.end_time - exptStruct.start_time;

exptStruct.('pldaps_stim_onsets')       = [];%pldaps_stim_onsets;
exptStruct.('plexon_stim_onsets')       = plexon_stim_onsets;

exptStruct.('trial_num')                = trial_num;
exptStruct.('full_valid')               = full_valid;

exptStruct.('trial_img_durration_list') = trial_img_durration_list;

%exptStruct.('plx_isi')                  = plx_isi;
%exptStruct.('pds_isi')                  = pds_isi;
%% added 3-25-2020 to beable to concatenate exptstructs
%exptStruct.('trial_ori_list')           = [];%trial_ori_list;
%exptStruct.('trial_contrast_list')      = [];%trial_contrast_list;
%exptStruct.('trial_dispersion_list')    = [];%trial_dispersion_list;

%exptStruct.('trial_stim_durations')     = [];%trial_stim_offset_list - trial_stim_onset_list;

%exptStruct.('num_successful_trials')    = num_successful_trials; % sanity check








% exptStruct.('stimulus_contrast')        = stimulus_contrast;
% exptStruct.('stimulus_ori')             = stimulus_ori;
% exptStruct.('stimulus_dispersion')      = stimulus_dispersion;
% exptStruct.('stimulus_iter')            = stimulus_iter;
%
%
% exptStruct.('stimulus_num')             = stimulus_num;
% exptStruct.('stimulus_images')          = stimulus_images; % number 1-161 which specifies unique stimulus type
%
% exptStruct.('stimulus_onsets')          = stimulus_onsets;
% exptStruct.('stimulus_offsets')         = stimulus_onsets + stim_on_duration;
%
% %exptStruct.('trial_saccade_onset')      = trial_saccade_onset_list;
%
% exptStruct.('stimulus_on_duration')     = stim_on_duration;
% exptStruct.('stimulus_off_duration')    = stim_off_duration;
%
% %exptStruct.('pldaps_stim_onsets')       = pldaps_stim_onsets;
% %exptStruct.('plexon_stim_onsets')       = plexon_stim_onsets;
% %exptStruct.('plx_isi')                  = plx_isi;
% %exptStruct.('pds_isi')                  = pds_isi;
% %% added 3-25-2020 to beable to concatenate exptstructs
% %exptStruct.('trial_ori_list')           = [];%trial_ori_list;
% %exptStruct.('trial_contrast_list')      = [];%trial_contrast_list;
% %exptStruct.('trial_dispersion_list')    = [];%trial_dispersion_list;
%
% %exptStruct.('trial_stim_durations')     = [];%trial_stim_offset_list - trial_stim_onset_list;
%
% %exptStruct.('num_successful_trials')    = num_successful_trials; % sanity check
% exptStruct.('total_duration')           = exptStruct.end_time - exptStruct.start_time;
%
%
