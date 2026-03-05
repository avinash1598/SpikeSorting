function exptStruct_list = ga_get_event_onsets_dual_electrode(recordingStruct)

VERSION                         = 1.0;

%% isolate start & end times for each individual experiment

% no. of experiments (this is specified in 'recordingStruct')
num_expts                   = nan;
if(iscell(recordingStruct.experiment_names))
    num_expts               = length(recordingStruct.experiment_names);
else
    num_expts               = 1;
end

% each experiment starts & ends with this timestamp
EXPT_TIMESTAMP              = '11111111111111'; %this is the 14 bits up that signal the start or end of exp (this def in pltps) %THINK stop/start codon

% Mode 3 -- strobed events
STROBE_CHANNEL_ID           = 257; %the strobed word channel is ALWAYS 257
    
% PLEXON timestamps: get strobed events
[~, tsevs, svStrobed]    = plx_event_ts(recordingStruct.pl2_file_path, STROBE_CHANNEL_ID);
plx.eventChannels.events=tsevs;
plx.eventChannels.values=svStrobed;
if isfield(recordingStruct,'pl2_file_path_2')
    [~, tsevs2, svStrobed2]    = plx_event_ts(recordingStruct.pl2_file_path_2, STROBE_CHANNEL_ID);
    plx.eventChannels.events=[plx.eventChannels.events; tsevs2+recordingStruct.frame_offset/40000+1000];%TODO: make sampling rate a variable!
    plx.eventChannels.values=[plx.eventChannels.values; svStrobed2];
end

[interpolationTimesPDS, interpolationTimesPlx, maxreconstructionerrorInterp, firstTrialStart, PL2PTBfit, PL2PTB, PTB2PL, maxreconstructionerror] = syncPlexonClock_gaby(recordingStruct.PLDAPS_filePaths, plx);   
recordingStruct.timing.interpolationTimesPDS=interpolationTimesPDS;
recordingStruct.timing.interpolationTimesPlx=interpolationTimesPlx;
recordingStruct.timing.maxreconstructionerrorInterp=maxreconstructionerrorInterp;
recordingStruct.firstTrialStart=firstTrialStart;
recordingStruct.timing.PL2PTBfit=PL2PTBfit;
recordingStruct.timing.PL2PTB=PL2PTB;
recordingStruct.timing.PTB2PL=PTB2PL;
recordingStruct.timing.maxreconstructionerror=maxreconstructionerror;


% my timestamps are labeled with this bit mask (refer to
% BasicCharacterization.sendDigitalEvent.m)
bit_mask                    = 2^(15-1);
myIndices                   = plx.eventChannels.values > bit_mask;
myDigiEventsTS              = plx.eventChannels.events(myIndices);
myDigiEvents                = plx.eventChannels.values(myIndices);
assert(length(myDigiEventsTS)==length(myDigiEvents),sprintf('\n number of events & timestamps don''t match! \n'));

% there are cases when strobe bits didn't reset to zero in a timely
% manner. This will lead to extra timestamps that occur within
% 1 millisecond. Let's ignore these events.
delta_ts                    = diff(myDigiEventsTS);
ignore_me                   = find(delta_ts < 0.001) + 1;
myDigiEventsTS(ignore_me)   = [];
myDigiEvents(ignore_me)     = [];

bit_word                    = dec2bin(myDigiEvents - bit_mask);
% bit_states                  = bin2dec(bit_word(:,end-3:end));
% bit_trial_id                = bin2dec(bit_word(:,1:end-4));
bit_states_ts               = myDigiEventsTS;
% num_timestamps              = length(bit_states_ts);

% Isolate timestamps for each experiment session.
for t = 1:size(bit_word,1)
    tmp(t) = strcmp(EXPT_TIMESTAMP, bit_word(t,:));
end
expt_endpoints_idx0         = find(tmp);

%always take the next smaller timestamp from firstTrialStart
expt_endpoints_sec=zeros(length(recordingStruct.experiment_names),2);
expt_endpoints_idx=zeros(length(recordingStruct.experiment_names),2);
if (bit_states_ts(expt_endpoints_idx0(1))>min(recordingStruct.firstTrialStart))
    %take first timestamp
    expt_endpoints_idx0=[1 expt_endpoints_idx0];
end
if (bit_states_ts(expt_endpoints_idx0(end))<max(recordingStruct.firstTrialStart))
    %take last timestamp
    expt_endpoints_idx0=[expt_endpoints_idx0 length(bit_states_ts)];
end
for i=1:length(recordingStruct.experiment_names)
    j=sum(bit_states_ts(expt_endpoints_idx0)<recordingStruct.firstTrialStart(i));
    expt_endpoints_sec(i,:) = bit_states_ts(expt_endpoints_idx0(j:j+1));
    expt_endpoints_idx(i,:) = expt_endpoints_idx0(j:j+1);
end
% % if you don't have the correct number of EXPT_TIMESTAMPs, you'll have to
% % double-check this manually...
% if( numel(expt_endpoints_idx) < 2 * num_expts)
%     warning(sprintf('\nYOU NEED TO CHECK EXPT START & END TIMESTAMPS: not enough session timestamps!!!\n'));
%     keyboard
%     % manual intervention. I had to manually check the start & end timestamps
%     % for each session since I started recording AFTER pldaps started. I missed
%     % the timestamp that indicates the beginning of the very first session.
%     expt_endpoints_idx  = [1, expt_endpoints_idx]; 
%     
%  
% elseif(numel(expt_endpoints_idx) > 2 * num_expts)
%     warning(sprintf('\nYOU NEED TO CHECK EXPT START & END TIMESTAMPS: did you run more sessions?\n'));
%     
%     % manual intervention for 3/13/2019. I had to manually check the start & end timestamps
%     % for each session since I ran a couple of extra sessions by mistake
%     session_timestamp_idx      = [];
%     for t = 1 : num_expts
%         session_timestamp_idx  = cat(2, session_timestamp_idx, recordingStruct.experiment_timestamp_index{t});
%     end
%     expt_endpoints_idx         = expt_endpoints_idx(session_timestamp_idx);
% end
%expt_endpoints_sec             = bit_states_ts(expt_endpoints_idx);


exptStruct_list         = cell(num_expts, 1);
for i_expt  = 1:num_expts

    % make new 'experiment struct' for each experiment
    exptStruct              = struct;
    
    % copy information from recording struct
    exptStruct.subject              = recordingStruct.subject;
    exptStruct.date                 = recordingStruct.date;
    exptStruct.visual_area          = recordingStruct.visual_area;
    exptStruct.visual_area_1        = recordingStruct.visual_area_1;
    exptStruct.visual_area_2        = recordingStruct.visual_area_2;
    exptStruct.hemisphere           = recordingStruct.hemisphere;
    
    exptStruct.gridXY               = recordingStruct.gridXY;
    exptStruct.RF_center_deg        = recordingStruct.RF_center_deg;
    %exptStruct.unitAreaId           = recordingStruct.('unitAreaId');
    %exptStruct.unitArea             = recordingStruct.('unitArea'); 
    
    exptStruct.data_folder          = recordingStruct.data_folder;
    exptStruct.pl2_file_path        = recordingStruct.pl2_file_path;
    %exptStruct.dat_file_path        = recordingStruct.dat_file_path;
    exptStruct.trial_matrix_path    = recordingStruct.trial_matrix_paths{i_expt};
    exptStruct.PLDAPS_file_path     = recordingStruct.PLDAPS_filePaths{i_expt};
    exptStruct.experiment_name      = recordingStruct.experiment_names{i_expt};
    
 
    % start & end of experiment
    exptStruct.start_time           = expt_endpoints_sec(i_expt,1);
    exptStruct.end_time             = expt_endpoints_sec(i_expt,2);
    exptStruct.total_duration       = exptStruct.end_time - exptStruct.start_time;
    exptStruct.timing               = recordingStruct.timing;
    exptStruct.firstTrialStart      = recordingStruct.firstTrialStart(i_expt);

    % digital events for this experiment
    digital_events_idx_start        = expt_endpoints_idx(i_expt,1);
    digital_events_idx_end          = expt_endpoints_idx(i_expt,2);
    exptStruct.digital_events       = myDigiEvents(digital_events_idx_start+1 : digital_events_idx_end-1);
    exptStruct.digital_events_ts    = myDigiEventsTS(digital_events_idx_start+1 : digital_events_idx_end-1);
    
    %q=find(cellfun(@(X) strcmp(X,'MGS'),recordingStruct.shortcuts(:,2)));
    if (strcmp(recordingStruct.experiment_shortcuts{i_expt},'MGS'))
        
        % append stimulus timestamps to new struct fields
        exptStruct                  = get_timeStamps_MGS(exptStruct);
        
        % save out 'exptStruct' 
        exptStruct_folder           = [recordingStruct.default_folders.sorted_meta recordingStruct.experiment_shortcuts{i_expt} filesep 'singlePDS'];
        exptStruct_filename         = sprintf('%s_%s_%s_exptStruct.mat', exptStruct.subject, exptStruct.date, exptStruct.experiment_name);
        exptStruct.exptStruct_filepath         = fullfile(exptStruct_folder, exptStruct_filename);
        
        save(exptStruct.exptStruct_filepath, 'exptStruct');
        
    elseif (strcmp(recordingStruct.experiment_shortcuts{i_expt},'ODM'))
        
        exptStruct              = get_timeStamps_odm_dual_electrode(exptStruct,plx);

        % save out 'exptStruct' 
        exptStruct_folder           = [recordingStruct.default_folders.sorted_meta recordingStruct.experiment_shortcuts{i_expt} filesep 'singlePDS'];
        exptStruct_filename         = sprintf('%s_%s_%s_exptStruct.mat', exptStruct.subject, exptStruct.date, exptStruct.experiment_name);
        exptStruct.exptStruct_filepath         = fullfile(exptStruct_folder, exptStruct_filename);
        
        save(exptStruct.exptStruct_filepath, 'exptStruct');
    end
    
    exptStruct_list{i_expt}  = exptStruct;
        
end

 