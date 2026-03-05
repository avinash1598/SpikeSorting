function exptStruct     = get_timeStamps_uncertaintyFix_722(exptStruct,i_expt)
% decode timestamps in Plexon recordings.

% PLDAPS trial matrix
load(exptStruct.trial_matrix_path, 'S');
%load('/Volumes/share/users/Zoe/Tommy Recording/04-04-2019/UncertaintyFix_tommy_01.mat')
num_trials                  = size(S.trialMatrix, 1);

% module name
modName                     = S.modName;

% my states
START                   = S.(modName).states.START;
FP_ON                   = S.(modName).states.FP_ON;
FP_HOLD                 = S.(modName).states.FP_HOLD;
STIM_ON                 = S.(modName).states.STIM_ON;
FP_OFF                  = S.(modName).states.FP_OFF;
TRIAL_COMPLETE          = S.(modName).states.TRIAL_COMPLETE;
BREAK_FIX               = S.(modName).states.BREAK_FIX;
if(BREAK_FIX < 0)
    BREAK_FIX                   = 2^4 + BREAK_FIX;
end

% TRIAL_OUTCOMES
SUCCESSFUL_TRIAL        = 1;
BREAK_FIXATION_TRIAL    = -1;
PAUSED_TRIAL            = 0;

% number of states for a good trial 
num_states_good_trial         = TRIAL_COMPLETE;%FP_OFF + 1; % not sure if should be trial compleate or 6... check.. not used...


% PLDAPS timestamps
load(exptStruct.PLDAPS_file_path,'-mat'); % this loads 'PDS'
%load('/Volumes/share/users/Zoe/Tommy Recording/tommy20190404UncertaintyFix.setup1751.PDS','-mat')
pldaps_stim_onsets  = nan(length(PDS.data), 1);
pldaps_stim_offsets  = nan(length(PDS.data), 1);
for i = 1:length(PDS.data)
    pldaps_stim_onsets(i) = PDS.data{i}.uncertaintyfix.states.timestamps.STIM_ON;
     pldaps_stim_offsets(i) = PDS.data{i}.uncertaintyfix.states.timestamps.FP_OFF;
end


% % PLEXON timestamps (strobed events)
% STROBE_CHANNEL_ID           = 1;
% [nevs, tsevs, svStrobed]    = plx_event_ts(exptStruct.pl2_file_path, STROBE_CHANNEL_ID);
% 
% % my timestamps are labeled with this bit mask (refer to
% % BasicCharacterization.sendDigitalEvent.m)
% bit_mask                    = 2^(15-1);
% myIndices                   = svStrobed > bit_mask;
% myDigiEventsTS              = tsevs(myIndices);
% myDigiEvents                = svStrobed(myIndices);
% assert(length(myDigiEventsTS)==length(myDigiEvents),sprintf('\n number of events & timestamps don''t match! \n'));
% 
% % there are cases when strobe bits didn't reset to zero in a timely
% % manner. This will lead to extra timestamps that occur within
% % 1 millisecond. Let's ignore these events.
% delta_ts                    = diff(myDigiEventsTS);
% ignore_me                   = find(delta_ts < 0.001) + 1;
% myDigiEventsTS(ignore_me)   = [];
% myDigiEvents(ignore_me)     = [];
% 
% % digital events across entrie recording
% bit_word                    = dec2bin(myDigiEvents - bit_mask);
% bit_trial_id                = bin2dec(bit_word(:,1:end-4));
% bit_trial_states            = bin2dec(bit_word(:,end-3:end));
% bit_trial_states_ts         = myDigiEventsTS;
% 
% % isolate digital events for this experiment
% this_expt_idx               = (bit_trial_states_ts > exptStruct.start_time) & (bit_trial_states_ts < exptStruct.end_time);
% bit_trial_id                = bit_trial_id(this_expt_idx);
% bit_trial_states            = bit_trial_states(this_expt_idx);
% bit_trial_states_ts         = bit_trial_states_ts(this_expt_idx);
% 
% % exclude trials that have NaN results (typically caused by a pause)
% nan_trials                              = find(isnan(S.trialMatrix(:,end)));
% nan_trials_index                        = ismember(bit_trial_id, nan_trials);
% bit_trial_id(nan_trials_index)          = [];
% bit_trial_states(nan_trials_index)      = [];
% bit_trial_states_ts(nan_trials_index)   = [];

% list of stim conditions for each trial
%num_timestamps              = length(bit_trial_states_ts);
trial_ori_list              = nan(num_trials, 1);
trial_contrast_list          = nan(num_trials, 1);
trial_dispersion_list       = nan(num_trials, 1);
%trial_sf_list               = nan(num_trials, 1);
%trial_size_list             = nan(num_trials, 1);
trial_stim_onset_list       = nan(num_trials, 1);
trial_stim_offset_list      = nan(num_trials, 1);


pds_trial_idx               = [];
%plexon_trial_idx            = [];
%plexon_stim_onsets          = [];
last_trial_idx              = 0;

i = 1;

% keeping track of unsuccessful trials for debugging
unsuccessfuls               = 0;

num_successful_trials=0;



if i_expt ~=4
offset = exptStruct.expt_1ststimTS - PDS.data{1}.trstart + PDS.data{1}.uncertaintyfix.states.timestamps.STIM_ON;
else
    offset = exptStruct.expt_1ststimTS - PDS.data{3}.trstart + PDS.data{3}.uncertaintyfix.states.timestamps.STIM_ON;
end


for i = 1:length(PDS.data)
        current_trial_id=i;
        if(S.trialMatrix(current_trial_id, end) == SUCCESSFUL_TRIAL)
            trial_stim_onset_list(current_trial_id)     = pldaps_stim_onsets(i) ;
            trial_stim_offset_list(current_trial_id)    =  pldaps_stim_offsets(i);
           trial_ori_list(current_trial_id)            = S.trialMatrix(current_trial_id, S.trialMatrix_index.ORIENTATION);
           trial_contrast_list(current_trial_id)            = S.trialMatrix(current_trial_id, S.trialMatrix_index.CONTRAST);
           trial_dispersion_list(current_trial_id)            = S.trialMatrix(current_trial_id, S.trialMatrix_index.DISPERSION);
        num_successful_trials=num_successful_trials+1;       
       
        realTimeOn(current_trial_id)= offset +  PDS.data{i}.trstart+    trial_stim_onset_list(current_trial_id) ;
         realTimeOff(current_trial_id)= offset +  PDS.data{i}.trstart+    trial_stim_offset_list(current_trial_id) ;
        else
            unsuccessfuls = unsuccessfuls + 1;
            realTimeOn(current_trial_id)=NaN;
            realTimeOff(current_trial_id)=NaN;
        end
      
    
    
end 

% % check timing b/w plexon & pldaps
% pds_time_list   = [];
% %plx_time_list   = [];
% 
% pds_isi      = [];
% %plx_isi      = [];
% for i = 1:numel(plexon_stim_onsets)
% %    plx_times   = plexon_stim_onsets(i);
%   pds_times   = pldaps_stim_onsets(i);
%     
%     % see if plexon timestamps match pldaps timestamps
%     match_idx   = ~isnan(plx_times);
%     plx_times   = plx_times(match_idx);
%    % pds_times   = pds_times(match_idx);
%     if(~iscolumn(plx_times)), plx_times = plx_times'; end
%    % if(~iscolumn(pds_times)), pds_times = pds_times'; end
%     
%     plx_isi      = cat(1, plx_isi, diff(plx_times));
%    % pds_isi      = cat(1, pds_isi, diff(pds_times));
%     
%     plx_time_list   = cat(1, plx_time_list, plx_times);
%    % pds_time_list   = cat(1, pds_time_list, pds_times);
% end

exptStruct.('trial_ori_list')           = trial_ori_list;
exptStruct.('trial_contrast_list')      = trial_contrast_list;
exptStruct.('trial_dispersion_list')    = trial_dispersion_list;

exptStruct.('trial_stim_durations')     = trial_stim_offset_list - trial_stim_onset_list;

exptStruct.('stimulus_onsets')          = realTimeOn;%trial_stim_onset_list;
exptStruct.('stimulus_offsets')         = realTimeOff;%trial_stim_offset_list;

exptStruct.('stimulus_on_duration')     = S.uncertaintyfix.states.duration.STIM_ON;
exptStruct.('stimulus_off_duration')    = S.uncertaintyfix.states.duration.FP_OFF;

exptStruct.('pldaps_stim_onsets')       = realTimeOn;%pldaps_stim_onsets;
%exptStruct.('plexon_stim_onsets')       = plexon_stim_onsets;
%exptStruct.('plx_isi')                  = plx_isi;
%exptStruct.('pds_isi')                  = pds_isi;

exptStruct.('num_successful_trials')    = num_successful_trials; % sanity check

%exptStruct.('total_duration')           = exptStruct.end_time - exptStruct.start_time;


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
