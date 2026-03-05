function exptStruct_list = ga_get_stimulus_onsets(recordingStruct)

VERSION                         = 1.0;


% add libraries & get folder locations to organize data
[general_anal_folder, electrodMap_folder, configFile_folder, sorted_data_folder] = ga_add_libraries();

if(~exist('recordingStruct','var') || ~isstruct(recordingStruct) )
    [config_filename, config_folder, ~]  = ...
        uigetfile({'*.m','All Files (*.*)'}, 'Select config file', configFile_folder, 'MultiSelect', 'off');
    [filepath,filename,ext] = fileparts(config_filename);
    funcHandle              = str2func(filename);
    addpath(config_folder);
    recordingStruct         = funcHandle();
end

%% isolate start & end times for each individual experiment

% no. of experiments (this is specified in 'recordingStruct')
num_expts                   = nan;
if(iscell(recordingStruct.experiment_names))
    num_expts               = length(recordingStruct.experiment_names);
else
    num_expts               = 1;
end

% each experiment starts & ends with this timestamp
EXPT_TIMESTAMP              = '11111111111111';

% Mode 3 -- strobed events
STROBE_CHANNEL_ID           = 257;
% PLEXON timestamps: get strobed events

[nevs, tsevs, svStrobed]    = plx_event_ts(recordingStruct.pl2_file_path, STROBE_CHANNEL_ID);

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

bit_word                    = dec2bin(myDigiEvents - bit_mask);
bit_states                  = bin2dec(bit_word(:,end-3:end));
bit_trial_id                = bin2dec(bit_word(:,1:end-4));
bit_states_ts               = myDigiEventsTS;
num_timestamps              = length(bit_states_ts);

% Isolate timestamps for each experiment session.
for t = 1:size(bit_word,1)
    tmp(t) = strcmp(EXPT_TIMESTAMP, bit_word(t,:));
end

expt_endpoints_idx         = find(tmp);

% this line is only for the 16 channel recording made 4-12-2019
%expt_endpoints_idx = [expt_endpoints_idx(1:3) expt_endpoints_idx(4)-1 expt_endpoints_idx(4:5)];        

% if experimenter forgot to start recording before PLDAPS started, you
% won't have the correct number of EXPT_TIMESTAMP's
if( numel(expt_endpoints_idx) < 2 * num_expts)
   expt_endpoints_idx  = [1, expt_endpoints_idx]; % commented out
  %  5/22/2020
   %expt_endpoints_idx  = [ expt_endpoints_idx(1:5),  expt_endpoints_idx(6)-1  expt_endpoints_idx(6:end)] ; % for 05-14-2020 recording
end
% added 02-01-2021 to account for issues in recording:
if strcmp(recordingStruct.date,'01312021')
 expt_endpoints_idx =expt_endpoints_idx([1 2 4 5 8 9 10 11]);   
end

if strcmp(recordingStruct.date,'02112021')
 expt_endpoints_idx =expt_endpoints_idx([1 2 3 4 5 6 7 8  10 11]);  % not sure whether to remove 9 or 10  
end

if strcmp(recordingStruct.date,'06112020')
    % take out start for block 8 which was ended early
     expt_endpoints_idx([15 16])=[];%
end

if strcmp(recordingStruct.date,'06012021')
 % block 3 has not end point (water pump issue/ premature abortion)
 expt_endpoints_idx([1])=[];%
   expt_endpoints_idx =[expt_endpoints_idx([1:5]) 5537 expt_endpoints_idx([6:end])] ;
end

if strcmp(recordingStruct.date,'06082021') % get rid of conf block 2
 % block 3 has not end point (water pump issue/ premature abortion)

   expt_endpoints_idx(5:6)=[];% =[expt_endpoints_idx([5]) ] ;
end

if strcmp(recordingStruct.date,'08172021') % get rid of conf block 2
 % block 1 & 6 has no end point (water pump issue/ premature abortion)
%keyboard
   %expt_endpoints_idx(1)=[];
   % expt_endpoints_idx =[expt_endpoints_idx([1:3]) 3959 expt_endpoints_idx([4:12]) 19044  expt_endpoints_idx([13:end])] ;
    expt_endpoints_idx =[expt_endpoints_idx([1:2])  expt_endpoints_idx([4:12]) 19044  expt_endpoints_idx([13:end])] ;
end

if strcmp(recordingStruct.date, '09152021')
  expt_endpoints_idx = expt_endpoints_idx([3 4 5  7 8 9 10 11]) ;
end

if strcmp(recordingStruct.date, '09252021')
  expt_endpoints_idx(4)=[];
end

if strcmp(recordingStruct.date, '09302021') % block 4 of expt had no trials 
  expt_endpoints_idx([9 10])=[]; % skip 9 & 10
end

if strcmp(recordingStruct.date, '02082023') 
    expt_endpoints_idx =[expt_endpoints_idx([1:9]) 12350  expt_endpoints_idx(10) 13948  expt_endpoints_idx([11:end])] ;
 expt_endpoints_idx(1)=[];
end

expt_endpoints_sec      = bit_states_ts(expt_endpoints_idx);

exptStruct_list         = [];



for i_expt  = 1:num_expts
    
    % make new 'experiment struct' for each experiment
    exptStruct              = struct;
    
    % copy information from recording struct
    exptStruct.subject              = recordingStruct.subject;
    exptStruct.date                 = recordingStruct.date;
    exptStruct.visual_area          = recordingStruct.visual_area;
    exptStruct.hemisphere           = recordingStruct.hemisphere;
    exptStruct.gridXY               = recordingStruct.gridXY;
    exptStruct.RF_center_deg        = recordingStruct.RF_center_deg;

    exptStruct.data_folder          = recordingStruct.data_folder;
    exptStruct.pl2_file_path        = recordingStruct.pl2_file_path;
    exptStruct.dat_file_path        = recordingStruct.dat_file_path;
    exptStruct.trial_matrix_path    = recordingStruct.trial_matrix_paths{i_expt};
    exptStruct.PLDAPS_file_path     = recordingStruct.PLDAPS_filePaths{i_expt};
    exptStruct.experiment_name      = recordingStruct.experiment_names{i_expt}; % changed 02192023
    %exptStruct.experiment_name      = recordingStruct.trialMatrix_filenames{i_expt};
    
    % start & end of experiment
    exptStruct.start_time           = expt_endpoints_sec(1 + 2*(i_expt-1)); % test w/ 1 & 2 for now
    exptStruct.end_time             = expt_endpoints_sec(2*(i_expt));
    
    if(contains(exptStruct.experiment_name,'Basic Characterization'))
        
        % append stimulus timestamps to new struct fields
        exptStruct              = get_timeStamps_basicChar(exptStruct);
        
        % save out 'exptStruct'
        exptStruct_folder       = fullfile(general_anal_folder, 'sortedData/BasicChar/');
        exptStruct_filename     = sprintf('%s_%s_%s_exptStruct.mat', exptStruct.subject, exptStruct.date, exptStruct.experiment_name);
        exptStruct_filepath     = fullfile(exptStruct_folder, exptStruct_filename);
        exptStruct.('where_am_i')   = exptStruct_folder;
        exptStruct.('who_am_i')     = exptStruct_filename;
        
        save(exptStruct_filepath, 'exptStruct');
       
    elseif(contains(exptStruct.experiment_name,'UncertaintyFix'))
        
        % append stimulus timestamps to new struct fields
        exptStruct              = get_timeStamps_uncertaintyFix(exptStruct);
        
        % save out 'exptStruct'
        exptStruct_folder       = fullfile(general_anal_folder,'sortedData/uncertaintyFix/');
        exptStruct_filename     = sprintf('%s_%s_%s_exptStruct.mat', exptStruct.subject, exptStruct.date, exptStruct.experiment_name);
        exptStruct_filepath     = fullfile(exptStruct_folder, exptStruct_filename);
        exptStruct.('where_am_i')   = exptStruct_folder;
        exptStruct.('who_am_i')     = exptStruct_filename;
        
        save(exptStruct_filepath, 'exptStruct');
        
        
%          elseif(contains(exptStruct.experiment_name,'Confidence'))
%         
%         % append stimulus timestamps to new struct fields
%         exptStruct              = get_timeStamps_confidence(exptStruct);
%         
%         % save out 'exptStruct'
%         exptStruct_folder       = fullfile(general_anal_folder,'sortedData/Confidence/');
%         exptStruct_filename     = sprintf('%s_%s_%s_exptStruct.mat', exptStruct.subject, exptStruct.date, exptStruct.experiment_name);
%         exptStruct_filepath     = fullfile(exptStruct_folder, exptStruct_filename);
%         exptStruct.('where_am_i')   = exptStruct_folder;
%         exptStruct.('who_am_i')     = exptStruct_filename;
%         
%         save(exptStruct_filepath, 'exptStruct');
        
        
         elseif(contains(exptStruct.experiment_name,'Confidence_BasicChar'))
        
        % append stimulus timestamps to new struct fields
        exptStruct              = get_timeStamps_confidence_BasicChar(exptStruct);
        
        % save out 'exptStruct'
        exptStruct_folder       = fullfile(general_anal_folder,'sortedData/Confidence_BasicChar/');
        exptStruct_filename     = sprintf('%s_%s_%s_exptStruct.mat', exptStruct.subject, exptStruct.date, exptStruct.experiment_name);
        exptStruct_filepath     = fullfile(exptStruct_folder, exptStruct_filename);
        exptStruct.('where_am_i')   = exptStruct_folder;
        exptStruct.('who_am_i')     = exptStruct_filename;
        
        %exptStruct_filepath = erase(exptStruct_filepath,'/home');
        %exptStruct_filepath=['/Volumes' exptStruct_filepath];
        
        save(exptStruct_filepath, 'exptStruct');
        
   %   keyboard
        
         elseif(contains(exptStruct.experiment_name,'Confidence'))
        
        % append stimulus timestamps to new struct fields
        exptStruct              = get_timeStamps_confidence(exptStruct);
        
        % save out 'exptStruct'
        exptStruct_folder       = fullfile(general_anal_folder,'sortedData/Confidence/');
        exptStruct_filename     = sprintf('%s_%s_%s_exptStruct.mat', exptStruct.subject, exptStruct.date, exptStruct.experiment_name);
        exptStruct_filepath     = fullfile(exptStruct_folder, exptStruct_filename);
        exptStruct.('where_am_i')   = exptStruct_folder;
        exptStruct.('who_am_i')     = exptStruct_filename;
        
        %exptStruct_filepath = erase(exptStruct_filepath,'/home');
        %exptStruct_filepath=['/Volumes' exptStruct_filepath];
        
        save(exptStruct_filepath, 'exptStruct');
        
        %keyboard
    elseif(contains(exptStruct.experiment_name,'Your expt name here'))
        
        
    else
        error('undefined experiment');
    end
    
    exptStruct_list = cat(1, exptStruct_list, exptStruct); % just need to
   % make fields the same (3-23-2020) % comented out 2/19/21 so that fields
   % in each task do not need to be the same
    
end

