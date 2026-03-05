function [exptStruct] = get_timeStamps_confidence_BasicChar(exptStruct)
%decode timestamps from Plexon digital events.
%load('/Volumes/share/users/Zoe/02152021_BC1.mat') % have saved everything up untill this point in this .mat

% % % PLDAPS trial matrix
 load(exptStruct.trial_matrix_path, 'S');
num_total_trials        = size(S.trialMatrix, 1);

% module name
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

hold_diff               = zeros( num_total_trials ,1);

% PLDAPS timestamps
PDS_exists              = false;
if(exist(exptStruct.PLDAPS_file_path) == 2 ) % exist returns '2' for a file
    PDS_exists              = true;
    load(exptStruct.PLDAPS_file_path,'-mat'); % this loads 'PDS'
    pldaps_stim_onsets  = cell(length(PDS.data), 1);
    for i = 1:length(PDS.data)
        pldaps_stim_onsets{i} = PDS.data{i}.confidence_basicchar.states.timestamps.IMG_ON;
        pldaps_fp_hold{i} = PDS.data{i}.confidence_basicchar.states.timestamps.FP_HOLD;
        hold_diff(i)= pldaps_stim_onsets{i}(1)-pldaps_fp_hold{i};
    end
else
    pldaps_stim_onsets  = nan;
end
% 
% pldaps_stim_onsets  = cell(length(PDS.data), 1);
% for i = 1:length(PDS.data)
%     pldaps_stim_onsets{i} = PDS.data{i}.confidence_basicchar.states.timestamps.IMG_ON;
%     pldaps_fp_hold{i} = PDS.data{i}.confidence_basicchar.states.timestamps.FP_HOLD;
%     hold_diff(i)= pldaps_stim_onsets{i}(1)-pldaps_fp_hold{i};
% end

% PLEXON timestamps (strobed events)
STROBE_CHANNEL_ID           = 257;
[nevs, tsevs, svStrobed]    = plx_event_ts(exptStruct.pl2_file_path, STROBE_CHANNEL_ID);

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
nan_trials                              = find(abs(S.trialMatrix(:,end))~=1); % 1= good trial, -1 = break fix, 0 = failure
%nan_trials                              = find(isnan(S.trialMatrix(:,end)));
nan_trials_idx                        = ismember(bit_trial_id, nan_trials);
bit_states(nan_trials_idx)            = [];
bit_trial_id(nan_trials_idx)            = [];
bit_states_ts(nan_trials_idx)           = [];
num_timestamps                          = length(bit_states_ts);

%% Pull relavent info from trial matrix:

stim_on_duration            = S.confidence_basicchar.states.duration.IMG_ON;
stim_off_duration           = S.confidence_basicchar.states.duration.IMG_OFF;

num_successful_trials       = 0;
num_breakfixations          = 0;

trial_outcomes              = S.trialMatrix(:,end);
%trial_index_presented       = find(~isnan(trial_outcomes));
%trial_index_presented       = find(abs(trial_outcomes)==1); % will also exclude no engagment
trial_index_presented = [];
%ind1= abs(trial_outcomes)==1;
ind1=(trial_outcomes)==1; % only fully valid fixtions (all 5 stim presented)

ind2 = hold_diff<.107;
trial_index_presented       = find(ind1 & ind2); % will also exclude no engagment

num_trials_presented        = max(trial_index_presented);%numel(trial_index_presented);

% prematurely_aborted         = ~(num_total_trials == num_trials_presented);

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

fpon                        = cell(num_total_trials, 1);
fphold                      = cell(num_total_trials, 1);
IMG_ON_FP_HOLD_DIFF         = cell(num_total_trials, 1);

pds_trial_idx               = [];
plexon_trial_idx            = [];
last_trial_idx              = 0;

plexon_stim_onsets          = cell(num_total_trials, 1);
plexon_trial_indices        = [];
i = 1;

%% Initialize saveing of per valid trial info
stimulus_images     = [];

stimulus_contrasts  = [];
stimulus_oris       = [];
stimulus_noiseIters = [];
stimulus_dispersions = [];

stimulus_onsets     = [];

trial_num           = [];
stimulus_num        = [];
full_valid          = [];

%%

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
        
        fp_on               = nan;
        fp_hold             = nan;
        
        start_time          = nan;
        img_onsets          = nan(1, num_images_per_trial);
        img_offsets         = nan(1, num_images_per_trial);
        trial_images     	= nan(1, num_images_per_trial);
        trial_contrasts     = nan(1, num_images_per_trial);
        trial_oris          = nan(1, num_images_per_trial);
        trial_noiseIters    = nan(1, num_images_per_trial);
        trial_dispersions   = nan(1, num_images_per_trial);
        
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
                    trial_dispersion(num_images_off)   = trial_matrix_dispersion(current_trial_id,num_images_off);

                    
                    num_images_off                  = num_images_off+1;
                    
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
        plexon_dispersions{current_trial_id}    = trial_dispersions;
        
        if((current_trial_id <= num_total_trials) && ~ismember(current_trial_id, plexon_trial_indices))
            valid_ind                               = isfinite(img_offsets);
            
            plexon_stim_onsets{current_trial_id}    = img_onsets(valid_ind) - start_time;
            trial_img_onset_list{current_trial_id}  = img_onsets(valid_ind);
            
            %fpon{current_trial_id} = fpOn;
            %fphold{current_trial_id} = fpHold;
            %IMG_ON_FP_HOLD_DIFF{current_trial_id} =img_onsets(1)-fpHold;
            
            %  plexon_stim_onsets{current_trial_id}    = img_onsets - start_time;
            % trial_img_onset_list{current_trial_id}  = img_onsets;
            
            plexon_trial_indices                    = cat(1, plexon_trial_indices, current_trial_id);
            
            stimulus_onsets                         = cat(1, stimulus_onsets, img_onsets(valid_ind)');
            stimulus_images                         = cat(1, stimulus_images, plexon_images{current_trial_id}');
            
            stimulus_contrasts                      = cat(1, stimulus_contrasts, plexon_contrasts{current_trial_id}');
            stimulus_oris                           = cat(1, stimulus_oris, plexon_oris{current_trial_id}');
            stimulus_noiseIters                     = cat(1, stimulus_noiseIters, plexon_noiseIters{current_trial_id}');
            stimulus_dispersions                     = cat(1, stimulus_dispersions, plexon_dispersions{current_trial_id}');

                        
            trial_num                               = cat(1, trial_num, repmat(current_trial_id, numel(img_onsets(valid_ind)),1));
            stimulus_num                            = cat(1,stimulus_num,(1:numel(img_onsets(valid_ind)))');
           
            if sum(valid_ind)==5
            full_valid                              = cat(1,full_valid, ones(numel(img_onsets(valid_ind)),1));
            else
           full_valid                              = cat(1,full_valid, zeros(numel(img_onsets(valid_ind)),1));
            end
        end
        
        
        assert(num_images_off <= (num_images_per_trial+1), sprintf('\n Mismatch in no. of images per trial!\n'));
        
        i = j + 1;
        
    else
        i = i + 1;
    end
    
    
end

% Save in expt struct:
exptStruct.('trial_ori_list')             = stimulus_oris;
exptStruct.('trial_contrast_list')        = stimulus_contrasts;
exptStruct.('trial_dispersion_list')      = stimulus_dispersions;
exptStruct.('trial_noiseSeed_list')       = stimulus_noiseIters;

exptStruct.('stimulus_num')               = stimulus_num;
exptStruct.('stimulus_images')            = stimulus_images; % number 1-161 which specifies unique stimulus type

exptStruct.('stimulus_onsets')            = stimulus_onsets;
exptStruct.('stimulus_offsets')           = stimulus_onsets + stim_on_duration;

exptStruct.('stimulus_on_duration')     = stim_on_duration;
exptStruct.('stimulus_off_duration')    = stim_off_duration;
exptStruct.('total_duration')           = exptStruct.end_time - exptStruct.start_time;

exptStruct.('pldaps_stim_onsets')       = pldaps_stim_onsets;
exptStruct.('plexon_stim_onsets')       = plexon_stim_onsets;

exptStruct.('trial_num')                = trial_num;
exptStruct.('full_valid')               = full_valid;

exptStruct.('trial_img_durration_list') = [];%trial_img_durration_list;



