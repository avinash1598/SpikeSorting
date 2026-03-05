function exptStruct     = get_timeStamps_confidence(exptStruct)

% decode timestamps in Plexon recordings.

% PLDAPS trial matrix
% es_path= exptStruct.trial_matrix_path ;
% es_path = erase(es_path,'/home');
% es_path=['/Volumes' es_path];
% exptStruct.trial_matrix_path=es_path;

load(exptStruct.trial_matrix_path, 'S');
%load('/Volumes/share/users/Zoe/Tommy Recording/04-04-2019/UncertaintyFix_tommy_01.mat')
num_trials                  = size(S.trialMatrix, 1);

% module name
modName                     = S.modName;

% my states
START                   = S.(modName).states.START;
FP_ON                   = S.(modName).states.FP_ON;
FP_HOLD                 = S.(modName).states.FP_HOLD;
CT_ON                   = S.(modName).states.CT_ON;
STIM_ON                 = S.(modName).states.STIM_ON;
REPORT                  = S.(modName).states.REPORT;
REPORT_MIN              = S.(modName).states.REPORT_MIN;
TRIAL_COMPLETE          = S.(modName).states.TRIAL_COMPLETE;
BREAK_FIX               = S.(modName).states.BREAK_FIX;
if(BREAK_FIX < 0)
    BREAK_FIX                   = 2^4 + BREAK_FIX;
end

% TRIAL_OUTCOMES
%SUCCESSFUL_TRIAL        = 1;
BREAK_FIXATION_TRIAL    = -1;
PAUSED_TRIAL            = 0;

% number of states for a good trial
num_states_good_trial         = TRIAL_COMPLETE;%FP_OFF + 1; % not sure if should be trial compleate or 6... check.. not used...


% % PLDAPS timestamps

%  load(exptStruct.PLDAPS_file_path,'-mat'); % this loads 'PDS'
% pldaps_stim_onsets  = nan(length(PDS.data), 1);
% for i = 1:length(PDS.data)
%     pldaps_stim_onsets(i) = PDS.data{i}.Confidence.states.timestamps.STIM_ON;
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

%bit_trial_id(16535:16540)=1024;
%bit_trial_id(8271:8276)=1024;
%for state =1:8 
%follow{state} = unique(bit_trial_states(find(bit_trial_states ==(state-1))+1));    
%end
%keyboard
% list of stim conditions for each trial
num_timestamps              = length(bit_trial_states_ts);
trial_ori_list              = nan(num_trials, 1);
trial_contrast_list          = nan(num_trials, 1);
trial_dispersion_list       = nan(num_trials, 1);
trial_noiseIter_list       = nan(num_trials, 1);


% List of valid trial timing:
trial_stim_onset_list       = nan(num_trials, 1);
trial_stim_offset_list      = nan(num_trials, 1);
trial_fp_on                 = nan(num_trials, 1);
trial_fp_hold               = nan(num_trials, 1);
trial_ct_on                 = nan(num_trials, 1);
trial_report_min            = nan(num_trials, 1);
trial_trial_complete        = nan(num_trials,1);

pds_trial_idx               = [];
plexon_trial_idx            = [];
plexon_stim_onsets          = [];
 last_trial_idx              = 0;

i = 1;


% keeping track of unsuccessful trials for debugging
unsuccessfuls               = 0;
num_successful_trials       = 0;
num_breakfixations          = 0;

alt_trial_id = 0; % longer recordings run out of unique time stamps
while i <= num_timestamps
    
    % task starts from the state, START
    current_trial_id    = bit_trial_id(i);
    
    % this indicates a new trial
    % NOTE: Rare cases of skipping the START state has been observed. The
    % next state, FP_ON, will also be used to determine a new trial.
    is_new_trial    = (bit_trial_states(i) == START) || (bit_trial_states(i) == FP_ON);
    

    if(is_new_trial && current_trial_id > last_trial_idx)
        
        % task sequence index
        task_states_idx = [];
        
        % iterate thru time stamps to collect a list of task states for a
        % single trial
        j = i;
        while(current_trial_id <= num_trials) && j<=num_timestamps
            %if j>2367
            %     keyboard
            % end
            if(bit_trial_id(j) == current_trial_id)
                
                if (bit_trial_states(j) ~= TRIAL_COMPLETE && bit_trial_states(j) ~= BREAK_FIX)%(bit_trial_states(j) ~= REPORT_MIN && bit_trial_states(j) ~= BREAK_FIX)
                    % collect states before running into TRIAL_COMPLETE/FP_OFF or
                    % BREAK_FIXATION
                    task_states_idx = cat(1, task_states_idx, j);
                else
                    % append the last state--either TRIAL_COMPLETE or
                    % BREAK_FIXATION. Afterwards, break out of this
                    % while-loop
                    task_states_idx = cat(1, task_states_idx, j);
                    break;
                end
                j = j + 1;
            elseif(bit_trial_id(j) ~= current_trial_id)
                
                if( bit_trial_states(j) ~= START)
                    j = j + 1;
                else
                    break;
                end
            end
            
        end % end of while loop for 'j'
        
        % we now have task states for this trial (task_states_idx)
        % iterate thru task sequences for this trial
        trial_start_time    = nan;
        fp_on   = nan;
        fp_hold    = nan;
        ct_on   = nan;
        
        stim_on             = nan;
        stim_off            = nan;
        report_min=nan;
        trial_complete=nan;
        %break_fix=nan;
        %saccade_onset       = nan;
        k           = 1;
        while(k <= length(task_states_idx))
            
            switch bit_trial_states(task_states_idx(k))
                
                case START
                    trial_start_time    = bit_trial_states_ts(task_states_idx(k));
                    
                case FP_ON
                    
                    fp_on    = bit_trial_states_ts(task_states_idx(k));
                    
                case FP_HOLD
                    
                    fp_hold    = bit_trial_states_ts(task_states_idx(k));
                    
                case CT_ON
                    
                    ct_on    = bit_trial_states_ts(task_states_idx(k));
                    
                case STIM_ON
                    
                    stim_on             = bit_trial_states_ts(task_states_idx(k));
                    
                case REPORT
                    
                    stim_off            = bit_trial_states_ts(task_states_idx(k));
                    
                case REPORT_MIN
                    
                    report_min    = bit_trial_states_ts(task_states_idx(k));
                    
                case BREAK_FIX
                    
                    pds_trial_idx       = cat(1, pds_trial_idx,     current_trial_id);
                    plexon_trial_idx    = cat(1, plexon_trial_idx,  current_trial_id);
                    plexon_stim_onsets  = cat(1, plexon_stim_onsets, nan);
                    alt_trial_id =alt_trial_id +1;
                    last_trial_idx      = current_trial_id;
                    if last_trial_idx==1023
                        last_trial_idx=-1;
                    end
                    num_breakfixations  = num_breakfixations + 1;
                    break;
                    
                case TRIAL_COMPLETE % not getting to trial complete
                    
                    pds_trial_idx       = cat(1, pds_trial_idx,     current_trial_id);
                    plexon_trial_idx    = cat(1, plexon_trial_idx,  current_trial_id);
                    plexon_stim_onsets  = cat(1, plexon_stim_onsets, stim_on - trial_start_time);
                    
                    trial_complete      = bit_trial_states_ts(task_states_idx(k));
                    
                    last_trial_idx      = current_trial_id;
                        alt_trial_id =alt_trial_id+1;
                      if last_trial_idx==1023
                        last_trial_idx=-1;
                    end
                    num_successful_trials = num_successful_trials + 1;
                    %  keyboard
                    break;
                    
                otherwise
                    error('Unknown state!');
            end
            k = k + 1;
        end % end of while loop for 'k'
        
        % if a valid decsion registered- save timing and stimulus information:
             if(S.trialMatrix(alt_trial_id, end) == S.Confidence.response.CORRECT | S.trialMatrix(alt_trial_id, end) == S.Confidence.response.INCORRECT)% hack for now %SUCCESSFUL_TRIAL)
            trial_stim_onset_list(alt_trial_id)     = stim_on;
            trial_stim_offset_list(alt_trial_id)    = stim_off;
            
            trial_fp_on(alt_trial_id)               = fp_on;
            trial_fp_hold(alt_trial_id)             = fp_hold;
            trial_ct_on(alt_trial_id)               = ct_on;
            trial_report_min(alt_trial_id)          = report_min;
            trial_trial_complete(alt_trial_id)      = trial_complete;
            
            
            trial_ori_list(alt_trial_id)            = S.trialMatrix(alt_trial_id, S.trialMatrix_index.ORIENTATION);
            trial_contrast_list(alt_trial_id)       = S.trialMatrix(alt_trial_id, S.trialMatrix_index.CONTRAST_IND);
            trial_dispersion_list(alt_trial_id)     = S.trialMatrix(alt_trial_id, S.trialMatrix_index.DISPERSION_IND);
            trial_noiseIter_list(alt_trial_id)     = S.trialMatrix(alt_trial_id, S.trialMatrix_index.STIM_ITER);

%         if(S.trialMatrix(current_trial_id, end) == S.Confidence.response.CORRECT | S.trialMatrix(current_trial_id, end) == S.Confidence.response.INCORRECT)% hack for now %SUCCESSFUL_TRIAL)
%             trial_stim_onset_list(current_trial_id)     = stim_on;
%             trial_stim_offset_list(current_trial_id)    = stim_off;
%             
%             trial_fp_on(current_trial_id)               = fp_on;
%             trial_fp_hold(current_trial_id)             = fp_hold;
%             trial_ct_on(current_trial_id)               = ct_on;
%             trial_report_min(current_trial_id)          = report_min;
%             trial_trial_complete(current_trial_id)      = trial_complete;
%             
%             
%             trial_ori_list(current_trial_id)            = S.trialMatrix(current_trial_id, S.trialMatrix_index.ORIENTATION);
%             trial_contrast_list(current_trial_id)       = S.trialMatrix(current_trial_id, S.trialMatrix_index.CONTRAST_IND);
%             trial_dispersion_list(current_trial_id)     = S.trialMatrix(current_trial_id, S.trialMatrix_index.DISPERSION_IND);
%             trial_noiseIter_list(current_trial_id)     = S.trialMatrix(current_trial_id, S.trialMatrix_index.STIM_ITER);

             else
            unsuccessfuls = unsuccessfuls + 1;
        end
        i= j+1;
    else
        i = i + 1;
    end
   
    
end % end of while loop for digital event timestamps

% check timing b/w plexon & pldaps
pds_time_list   = [];
plx_time_list   = [];

pds_isi      = [];
plx_isi      = [];
for i = 1:numel(plexon_stim_onsets)
    plx_times   = plexon_stim_onsets(i);
       % pds_times   = pldaps_stim_onsets(i);
    
    % see if plexon timestamps match pldaps timestamps
    match_idx   = ~isnan(plx_times);
    plx_times   = plx_times(match_idx);
    % pds_times   = pds_times(match_idx);
    if(~iscolumn(plx_times)), plx_times = plx_times'; end
   % if(~iscolumn(pds_times)), pds_times = pds_times'; end
    
    plx_isi      = cat(1, plx_isi, diff(plx_times));
   %  pds_isi      = cat(1, pds_isi, diff(pds_times));
    
    plx_time_list   = cat(1, plx_time_list, plx_times);
  %  pds_time_list   = cat(1, pds_time_list, pds_times);
end

% Save in expt struct:
exptStruct.('trial_ori_list')             = trial_ori_list;
exptStruct.('trial_contrast_list')        = trial_contrast_list;
exptStruct.('trial_dispersion_list')      = trial_dispersion_list;
exptStruct.('trial_noiseSeed_list')       = trial_noiseIter_list;

exptStruct.('stimulus_num')             = [];
exptStruct.('stimulus_images')          = []; % number 1-161 which specifies unique stimulus type

exptStruct.('stimulus_onsets')          = trial_stim_onset_list;
exptStruct.('stimulus_offsets')         = trial_stim_offset_list;

exptStruct.('stimulus_on_duration')     = S.(modName).states.duration.STIM_ON; % how long stimulus is suposed to remain on
exptStruct.('stimulus_off_duration')    = [];
exptStruct.('total_duration')           = exptStruct.end_time - exptStruct.start_time;


exptStruct.('pldaps_stim_onsets')       = [];%pldaps_stim_onsets;
exptStruct.('plexon_stim_onsets')       = plexon_stim_onsets;

exptStruct.('trial_img_durration_list') =[]; % come back to and fill in (new as of 3.2.21)

exptStruct.('trial_num')                = [];
exptStruct.('full_valid')               = [];


%exptStruct.('plx_isi')                  = plx_isi;
%exptStruct.('pds_isi')                  = pds_isi;

%exptStruct.('num_successful_trials')    = num_successful_trials; % sanity check

%exptStruct.('trial_stim_durations')     = trial_stim_offset_list - trial_stim_onset_list;



% exptStruct.('trial_ori_list')           = trial_ori_list;
% exptStruct.('trial_contrast_list')      = trial_contrast_list;
% exptStruct.('trial_dispersion_list')    = trial_dispersion_list;
% 
% exptStruct.('trial_stim_durations')     = trial_stim_offset_list - trial_stim_onset_list;
% 
% exptStruct.('stimulus_onsets')          = trial_stim_onset_list;
% exptStruct.('stimulus_offsets')         = trial_stim_offset_list;
% 
% exptStruct.('stimulus_on_duration')     = S.(modName).states.duration.STIM_ON; % how long stimulus is suposed to remain on
% 
% 
% exptStruct.('pldaps_stim_onsets')       = [];%pldaps_stim_onsets;
% exptStruct.('plexon_stim_onsets')       = plexon_stim_onsets;
% %exptStruct.('plx_isi')                  = plx_isi;
% %exptStruct.('pds_isi')                  = pds_isi;
% 
% exptStruct.('num_successful_trials')    = num_successful_trials; % sanity check
% exptStruct.('total_duration')           = exptStruct.end_time - exptStruct.start_time;


%% added 3-25-2020 to concatenate exptStructs
%exptStruct.('stimulus_images')          = [];
%exptStruct.('stimulus_off_duration')    = [];%stim_off_duration;
%exptStruct.('trial_saccade_onset')=[];
%exptStruct.('trial_saccade_onset')      = [];


% %% For debugging purposes only: check ISI b/w plexon & pldaps
% fig_id = figure;
% plot(exptStruct.plexon_stim_onsets, exptStruct.pldaps_stim_onsets, 'ok', 'markersize',5);
% hold on
% %plot([0.2,0.4],[0.2,0.4]);
% axis square;
% axis equal;
%
% xlabel('Plexon stim onset');
% ylabel('PLDAPS stim onset');
% title(exptStruct.date);
