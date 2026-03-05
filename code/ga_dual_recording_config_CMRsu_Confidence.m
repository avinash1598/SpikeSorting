function recordingStruct     = ga_dual_recording_config_CMRsu_Confidence(default_folders)
%% ON HOLD UNTIL RECORDINGS ARE MERGED


% This configuration file returns a struct, 'recordingStruct'.
% This struct contains all parameters for a single recording, which should
% typically include multiple experiments. In most cases, it is advised to
% have 'basic characterization' experiments at the beginning & end of the
% recording to assess the quality of visual sensory cortices. 
%
% Categories to keep in mind:
% 
% 1. Location of PL2 file(s)
% 2. Location of trial matrix file (created by 'createTrialMatrix()')
% 3. Location of PLDAPS logs 
% 4. Experiment logs: electrode site, hand-mapped RF center, etc.
% 5. Kilosort parameters
%
%
%
% 2/19/2018, yoon (yoonbai@utexas.edu)
% 12/08/2022, JOM modified for two electrode setup and better
%               automatization
% 02/18/2023 Zoe made this version for confdeince experiments which may or
% may not have 2 electrodes in V1

electrodeDescriptionGood='r'
while strcmp(electrodeDescriptionGood,'r')
    % make new struct
    recordingStruct                 = struct;
    
    % Number of probes
    recordingStruct.nProbe = input('Number of probes :\n Visual area for first electrode? [1]:    ','s');
    if isempty(recordingStruct.nProbe)
       recordingStruct.nProbe = '1';
    end
    
    
    %first electrode
    recordingStruct.visual_area_1 = input('Experimental settings for FIRST electrode:\n Visual area for first electrode? [V1]:    ','s');
    if isempty(recordingStruct.visual_area_1)
        recordingStruct.visual_area_1 = 'V1';
    end
    %shortcut
    va1=recordingStruct.visual_area_1;
    recordingStruct.hemisphere.(va1) = input(['Hemisphere for ' va1 '? [right]:    '],'s');
    if isempty(recordingStruct.hemisphere.(va1))
        recordingStruct.hemisphere.(va1) = 'right';
    end
    recordingStruct.gridXY.(va1)=[nan nan];
    h=input(['X location in grid for ' va1 '?:    ']);
    if isnumeric(h) && ~isempty(h)
        recordingStruct.gridXY.(va1)(1) = h;
        h=input(['Y location in grid for ' va1 '?:    ']);
        if isnumeric(h) && ~isempty(h)
            recordingStruct.gridXY.(va1)(2) = h;
        end
    end
    recordingStruct.RF_center_deg=[nan nan];
    h=input('X position of RF?:    ');
    if isnumeric(h) && ~isempty(h)
        recordingStruct.RF_center_deg(1) = h;
        h=input('Y position of RF?:    ');
        if isnumeric(h) && ~isempty(h)
            recordingStruct.RF_center_deg(2) = h;
        end
    end
    
    if strcmp(recordingStruct.nProbe,'2')
    %second electrode
    recordingStruct.visual_area_2 = input('Experimental settings for SECOND electrode:\n Visual area for first electrode? [V1_2]:    ','s');
    if isempty(recordingStruct.visual_area_2)
        recordingStruct.visual_area_2 = 'V1_2';
    end
    %shortcut
    va2=recordingStruct.visual_area_2;
    recordingStruct.hemisphere.(va2) = input(['Hemisphere for ' va2 '? [right]:    '],'s');
    if isempty(recordingStruct.hemisphere.(va2))
        recordingStruct.hemisphere.(va2) = 'right';
    end
    recordingStruct.gridXY.(va2)=[nan nan];
    h=input(['X location in grid for ' va2 '?:    ']);
    if isnumeric(h) && ~isempty(h)
        recordingStruct.gridXY.(va2)(1) = h;
        h=input(['Y location in grid for ' va2 '?:    ']);
        if isnumeric(h) && ~isempty(h)
            recordingStruct.gridXY.(va2)(2) = h;
        end
    end
    end
    %check
    unfold(recordingStruct)
    electrodeDescriptionGood=lower(input('Does this look good? [Y]/N/R(epeat):    ','s'));
end
if strcmp(electrodeDescriptionGood,'n')
    error('Aborting. Check whether this is the right function to use for your purpose.')
end
%Make a more convenient, indexable variable
if strcmp(recordingStruct.nProbe,'1')
recordingStruct.visual_area={recordingStruct.visual_area_1};
elseif strcmp(recordingStruct.nProbe,'2')
    recordingStruct.visual_area={recordingStruct.visual_area_1; recordingStruct.visual_area_2};
end
recordingStruct.default_folders=default_folders;

%% 1. Location of recordings
recordingStruct.data_folder             = uigetdir('/media/data/share/users/Zoe/rig1/Ziggy/', 'Select recording directory');
directoryname                           = split(recordingStruct.data_folder,filesep);
recordingStruct.recordings_directory    = [char(join(directoryname(1:end-1),filesep,1)) filesep]; %% This is NEW!!!!!
recordingStruct.experiment_folder       = [directoryname{end} filesep];

h=dir([recordingStruct.data_folder '/*.pl2']);
if ~isempty(h)
    if length(h)==1
        pl2_filename=h.name;
    else
        hn=arrayfun(@(X) X.name,h,'UniformOutput',false);
        disp(cell2table(hn, 'Rownames',cellstr(split(num2str(1:size(hn,1)))),'VariableNames',{'Plexon_filenames'}))
        hx=input(['Choose Plexon file(s) (space separated indices) (1-[' num2str(size(hn,1)) ']):    '],'s');
        if isempty(hx)
            pl2_filename=hn{end};
        else
            hy=cellfun(@(X) str2double(X), split(hx));
            if length(hy)==1 && (min(hy)>0) && (max(hy)<=length(hn))
                pl2_filename=hn{hy(1)};
            elseif length(hy)==2 && (min(hy)>0) && (max(hy)<=length(hn))
                pl2_filename=hn{hy(1)};
                pl2_filename_2=hn{hy(2)};
            else
                keyboard
            end
        end
    end
else
    error(['No Plexon file (.pl2) found) in ' recordingStruct.data_folder])
end

recordingStruct.pl2_file_path           = fullfile(recordingStruct.data_folder, pl2_filename);
if exist('pl2_filename_2','var')
    recordingStruct.pl2_file_path_2           = fullfile(recordingStruct.data_folder, pl2_filename_2);
end
recordingStruct.data_file_extension     = '.dat';    % Data file format (will need to convert pl2 to dat)
recordingStruct.data_file_name.(va1)          = [pl2_filename(1:end-4) '_' va1 recordingStruct.data_file_extension];
recordingStruct.dat_file_path.(va1)           = fullfile(recordingStruct.data_folder,['Kilosort3u_' va1], recordingStruct.data_file_name.(va1));
recordingStruct.kilosort_folder.(va1)         = [recordingStruct.data_folder filesep 'Kilosort3u_' va1 filesep];

if strcmp(recordingStruct.nProbe,'2')
recordingStruct.data_file_name.(va2)          = [pl2_filename(1:end-4) '_' va2 recordingStruct.data_file_extension];
recordingStruct.dat_file_path.(va2)           = fullfile(recordingStruct.data_folder,['Kilosort3u_' va2], recordingStruct.data_file_name.(va2));
recordingStruct.kilosort_folder.(va2)         = [recordingStruct.data_folder filesep 'Kilosort3u_' va2 filesep];
recordingStruct.config_filename               = [pl2_filename(1:end-4) '_3u_' va1 '_' va2 '.mat'];
else
recordingStruct.config_filename               = [pl2_filename(1:end-4) '_3u_' va1  '.mat'];
end

if exist([default_folders.configFile recordingStruct.config_filename],'file')
    warning([default_folders.configFile recordingStruct.config_filename ' exists.' ...
        'Please change "recordingStruct.config_filename" or it will get overwritten.'])
    keyboard
end

%make Kilosort folders
if ~exist(recordingStruct.kilosort_folder.(va1),"dir")
    mkdir(recordingStruct.kilosort_folder.(va1))
end
if strcmp(recordingStruct.nProbe,'2')
if ~exist(recordingStruct.kilosort_folder.(va2),"dir")
    mkdir(recordingStruct.kilosort_folder.(va2))
end
end
%% 2. Location of PLDAPS logs (use cell array, even for single experiments)


PlDAPSfilesGood='r';
while strcmp(PlDAPSfilesGood,'r')
    
    h=dir([recordingStruct.data_folder '/*.PDS']);
    hl=dir([recordingStruct.data_folder '/*.pds']);
    if ~isempty(h) && ~isempty(hl)
        hn=[arrayfun(@(X) X.name,h,'UniformOutput',false);arrayfun(@(X) X.name,hn,'UniformOutput',false)];
    elseif ~isempty(hl)
        hn=arrayfun(@(X) X.name,hl,'UniformOutput',false);
    elseif ~isempty(h)
        hn=arrayfun(@(X) X.name,h,'UniformOutput',false);
        if length(hn)==1
            recordingStruct.PLDAPS_log{1}=hn{1};
            recordingStruct.PLDAPS_filePaths=cellfun(@(X) fullfile(recordingStruct.data_folder, X),recordingStruct.PLDAPS_log,'UniformOutput',false);
        else
            %exclude 'HandMapper'
            hn=hn(cellfun(@(X) isempty(X), regexp(hn,'HandMapper')));
            %sort according to time
            ht=regexp(hn,'\w(\d\d\d\d).[pP][dD][sS]','tokens');
            [~,hI]=sort(cellfun(@(X) str2double(X{:}),ht));
            disp(cell2table(hn(hI), 'Rownames',cellstr(split(num2str(1:size(hn,1)))),'VariableNames',{'PLDAPS_log'}))
            hx=input('Type a (space separated) list of indices for the desired files (in order):    ','s');
            if isempty(hx)
                disp('No input, choosing all.')
                recordingStruct.PLDAPS_log=hn(hI);
                recordingStruct.PLDAPS_filePaths=cellfun(@(X) fullfile(recordingStruct.data_folder, X),recordingStruct.PLDAPS_log,'UniformOutput',false);
            else
                recordingStruct.PLDAPS_log=hn(hI(cellfun(@(X) str2double(X), split(hx))));
                recordingStruct.PLDAPS_filePaths=cellfun(@(X) fullfile(recordingStruct.data_folder, X),recordingStruct.PLDAPS_log,'UniformOutput',false);
            end
        end
    else
        error(['No PLDAPS_log file (.pds) found) in ' recordingStruct.data_folder])
    end

    h=regexp(recordingStruct.PLDAPS_log{1},'^(\w+)\d\d\d\d\d\d\d\d\w','tokens');
    if ~isempty(h)
        recordingStruct.subject          = h{1}{1};
    else
        recordingStruct.subject          =input('Subject:    ','s');
    end
    h=regexp(recordingStruct.PLDAPS_log{1},'^\w+\d\d(\d\d\d\d\d\d)\w','tokens');
    if ~isempty(h)
        recordingStruct.date          = h{1}{1};
    else
        recordingStruct.date          =input('Date:    ','s');
    end

%% 3. Location of trial matrix (use cell array, even for single experiments)
    
    h=dir([recordingStruct.data_folder '/*.mat']);
    if ~isempty(h)
        if length(h)==1
            recordingStruct.trialMatrix_filenames{1}=h.name;
            recordingStruct.trial_matrix_paths=cellfun(@(X) fullfile(recordingStruct.data_folder, X),recordingStruct.trialMatrix_filenames,'UniformOutput',false);
        else
            hn=arrayfun(@(X) X.name,h,'UniformOutput',false);
            disp(cell2table(hn, 'Rownames',cellstr(split(num2str(1:size(hn,1)))),'VariableNames',{'trialMatrix_filenames'}))
            hx=input('Type a (space separated) list of indices for the desired files (in order):    ','s');
            if isempty(hx)
                disp('No input, choosing first.')
                recordingStruct.trialMatrix_filenames=hn(1:length(recordingStruct.PLDAPS_log));
                recordingStruct.trial_matrix_paths=cellfun(@(X) fullfile(recordingStruct.data_folder, X),recordingStruct.trialMatrix_filenames,'UniformOutput',false);
            else
                recordingStruct.trialMatrix_filenames=hn(cellfun(@(X) str2double(X), split(hx)));
                recordingStruct.trial_matrix_paths=cellfun(@(X) fullfile(recordingStruct.data_folder, X),recordingStruct.trialMatrix_filenames,'UniformOutput',false);
            end
        end
    else
        error(['No trialMatrix file (.mat) found) in ' recordingStruct.data_folder])
    end

    %check
    disp(cell2table([recordingStruct.PLDAPS_log recordingStruct.trialMatrix_filenames],...
        'Rownames',cellstr(split(num2str(1:size(recordingStruct.trialMatrix_filenames,1)))),'VariableNames',{'PLDAPS_log';'trialMatrix_filenames'}))
    PlDAPSfilesGood=lower(input('Does this look good? [Y]/N/R(epeat):    ','s'));
end
if strcmp(PlDAPSfilesGood,'n')
    error('Aborting. Check whether this is the right function to use for your purpose.')
end



%% 4. Experiment summary of electrode site, RF center, etc.

%shortcuts; get from trialMatrix filenames?
recordingStruct.shortcuts={};
recordingStruct.shortcuts{1,1}='(Flex_BasicChar)';
recordingStruct.shortcuts{1,2}='FlexBC';
recordingStruct.shortcuts{2,1}='(OriDiscMonkey)';
recordingStruct.shortcuts{2,2}='ODM';

recordingStruct.experiment_names= cellfun(@(X) char(X{:}),regexp(recordingStruct.trialMatrix_filenames,'(_\d\d).mat','tokens'), 'UniformOutput',false);
recordingStruct.experiment_IDs=zeros(size(recordingStruct.experiment_names));
recordingStruct.experiment_shortcuts=cell(size(recordingStruct.experiment_names));
for k=1:size(recordingStruct.shortcuts,1)
    h=recordingStruct.experiment_names;
    hm=cellfun(@(X) replace(char(X{:}),recordingStruct.shortcuts{k,1}(2:end-1),recordingStruct.shortcuts{k,2}),...
        regexp(recordingStruct.trialMatrix_filenames,recordingStruct.shortcuts{k,1},'tokens'), 'UniformOutput',false);
    recordingStruct.experiment_names= cellfun(@(X,Y) [X Y], hm, h, 'UniformOutput',false);
    hm=cellfun(@(X) ~isempty(X),hm);
    recordingStruct.experiment_IDs(hm)=k;
    recordingStruct.experiment_shortcuts(hm)=recordingStruct.shortcuts(k,2);
    if sum(hm)
        %make experiment meta folder
        if ~exist([recordingStruct.default_folders.sorted_meta recordingStruct.shortcuts{k,2}],"dir")
            mkdir([recordingStruct.default_folders.sorted_meta recordingStruct.shortcuts{k,2}])
        end
        %make folder for combined sorted results
        if ~exist([recordingStruct.default_folders.sorted_results recordingStruct.shortcuts{k,2}],"dir")
            mkdir([recordingStruct.default_folders.sorted_results recordingStruct.shortcuts{k,2}])
        end
        %make folders for individual experiment metadata
        if ~exist([recordingStruct.default_folders.sorted_meta recordingStruct.shortcuts{k,2} filesep 'singlePDS'],"dir")
            mkdir([recordingStruct.default_folders.sorted_meta recordingStruct.shortcuts{k,2} filesep 'singlePDS'])
        end
    end
end

disp(cell2table([recordingStruct.experiment_names recordingStruct.trialMatrix_filenames],...
    'Rownames',cellstr(split(num2str(1:size(recordingStruct.trialMatrix_filenames,1)))),'VariableNames',{'experiment_names';'trialMatrix_filenames'}))
h=input('need keyboard to fix anything (Y/[N])','s');
if strcmpi(h,'y')
    keyboard
end

%% 5. recording parameters
%first, I want to cut the recording such that it starts 10 sec before the
%first experiment and ends 10 sec after the last experiment
pl2_filepath            = recordingStruct.pl2_file_path;

[OpenedFileName, Version, Freq, Comment, Trodalness, NPW, PreThresh, SpikePeakV, SpikeADResBits, SlowPeakV, SlowADResBits, Duration, DateTime] = plx_information(pl2_filepath);

disp(['Opened File Name: ' OpenedFileName]);
disp(['Version: ' num2str(Version)]);
disp(['Frequency : ' num2str(Freq)]);
disp(['Comment : ' Comment]);
disp(['Date/Time : ' DateTime]);
disp(['Duration : ' num2str(Duration)]);
disp(['Num Pts Per Wave : ' num2str(NPW)]);
disp(['Num Pts Pre-Threshold : ' num2str(PreThresh)]);
% some of the information is only filled if the plx file version is >102
if ( Version > 102 )
    if ( Trodalness < 2 )
        disp('Data type : Single Electrode');
    elseif ( Trodalness == 2 )
        disp('Data type : Stereotrode');
    elseif ( Trodalness == 4 )
        disp('Data type : Tetrode');
    else
        disp('Data type : Unknown');
    end
    
    disp(['Spike Peak Voltage (mV) : ' num2str(SpikePeakV)]);
    disp(['Spike A/D Resolution (bits) : ' num2str(SpikeADResBits)]);
    disp(['Slow A/D Peak Voltage (mV) : ' num2str(SlowPeakV)]);
    disp(['Slow A/D Resolution (bits) : ' num2str(SlowADResBits)]);
end


%determine size of input
[~,nSamples]=plx_adchan_samplecounts(OpenedFileName);

recordingStruct.rec_nSamples=nSamples(1,1);
recordingStruct.rec_srate=Freq;
recordingStruct.rec_duration=Duration;
recordingStruct.rec_FileName=OpenedFileName;
%% 6. isolate start & end times for each individual experiment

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

% start & end of experiment
recordingStruct.start_time           = expt_endpoints_sec(:,1);
recordingStruct.end_time             = expt_endpoints_sec(:,2);
recordingStruct.total_duration       = recordingStruct.end_time - recordingStruct.start_time;

% digital events for this experiment
recordingStruct.digital_events_idx_start        = expt_endpoints_idx(:,1);
recordingStruct.digital_events_idx_end          = expt_endpoints_idx(:,2);
recordingStruct.digital_events       = myDigiEvents;
recordingStruct.digital_events_ts    = myDigiEventsTS;


%% 5. Kilosort parameters

% h0=true;
% while h0
%     hn=dir([default_folders.electrodeMaps,'/*.mat']);
%     hn=arrayfun(@(X) X.name,hn,'UniformOutput',false);
%     disp(cell2table(hn, 'Rownames',cellstr(split(num2str(1:size(hn,1)))),'VariableNames',{'electrodeMaps'}))
%     hx=input('Choose electrode maps from list (space separated indices):    ','s');
%     hy=cellfun(@(X) str2double(X), split(hx));
%     if length(hy)==2 && (min(hy)>0) && (max(hy)<=length(hn))
%         ops_chanmap=hn(hy);
%         h0=false;
%     else
%         h=input('Cannot interpret last input, try again ([Y]/N)?   ','s');
%         if strcmpi(h,'n')
%             warning('Something went wrong. Do manual changes manually and continue.')
%             ops_chanmap={'?';'?'};
%             keyboard
%             h0=false;
%         end
%     end
% end

%ops.fbinary                 = recordingStruct.dat_file_path;	
%ops.chanMap                 = '/media/data/share/users/Julie/general_analysis/electrodeMaps/plexon_twins_32ch_50.mat'; 		
ops.fs                      = 40000;        % sampling rate (specific to PLEXON)
ops.fshigh                  = 300; %150;   % frequency for high pass filtering

%ops.root                    = recordingStruct.data_folder;%['/home/share/recordings/rig_1/', unitStruct.subject]; 
%ops.fbinary                 = recordingStruct.dat_file_path;%[ops.root, unitStruct.subject,'_',unitStruct.unit,'.dat']; % will be created for 'openEphys'		
%ops.fproc                   = [ops.root, 'temp_wh.dat']; % residual from RAM of preprocessed data		

ops.trange                  = [0 Inf]; % time range to sort  %better do during data extraction.
ops.NchanTOT                = 65; % total number of channels in your recording
ops.NchanRaw                = 32;

% minimum firing rate on a "good" channel (0 to skip)
ops.minfr_goodchannels      = 0.1; 

% threshold on projections (like in Kilosort1, can be different for last pass like [10 4])
ops.Th                      = [8 7];  

% how important is the amplitude penalty (like in Kilosort1, 0 means not used, 10 is average, 50 is a lot) 
ops.lam                     = 10;

% spatial constant in um for computing residual variance of spike
ops.sigmaMask               = 10; 

% blocks for registration. 0 turns it off, 1 does rigid registration. Replaces "datashift" option. 
ops.nblocks    = 1; %5;

% spatial smoothness constant for registration
ops.sig        = 10;   

ops.CAR=0;


%% danger, changing these settings can lead to fatal errors
% options for determining PCs
ops.spkTh                   = -6;      % spike threshold in standard deviations (-6)
ops.reorder                 = 1;       % whether to reorder batches for drift correction. 
ops.nskip                   = 10; %25;  % how many batches to skip for determining spike PCs
ops.nfilt_factor            = 4; % max number of clusters per good channel (even temporary ones)
ops.ntbuff                  = 64;    % samples of symmetrical buffer for whitening and spike detection
ops.NT                      = 128*1024 + ops.ntbuff;%64*1024+ ops.ntbuff; % must be multiple of 32 + ntbuff. This is the batch size (try decreasing if out of memory). 
ops.whiteningRange          = 32; % number of channels to use for whitening each channel
ops.nSkipCov                = 10; % compute whitening matrix from every N-th batch
ops.scaleproc               = 200;   % int16 scaling of whitened data
ops.nPCs                    = 3; % how many PCs to project the spikes into
ops.useRAM                  = 0; % not yet available
ops.GPU                     = 1; % has to be 1, no CPU version yet, sorry

%restrict analysis to experiments +-10 sec
ops.trange(1)=max(min(recordingStruct.start_time)-10,0);
h=(ceil(((max(recordingStruct.end_time)+10-ops.trange(1))*recordingStruct.rec_srate)/ops.NT)*ops.NT-2)/recordingStruct.rec_srate;
ops.trange(2)=min(ops.trange(1)+h,recordingStruct.rec_duration);

ops_chanmap{1} ='plexon_32ch_50_spatial_upsampled.mat'; % hack for now- 02192023

recordingStruct.kilosort_params.(va1)  = ops;
recordingStruct.kilosort_params.(va1).chanMap=[default_folders.electrodeMaps, ops_chanmap{1}];
h=load([default_folders.electrodeMaps, ops_chanmap{1}]);
recordingStruct.kilosort_params.(va1).NchanTOT=length(h.chanMap);
recordingStruct.kilosort_params.(va1).fbinary=recordingStruct.dat_file_path.(va1);
recordingStruct.kilosort_params.(va1).root  = recordingStruct.data_folder;
recordingStruct.kilosort_params.(va1).kilosort_folder=recordingStruct.kilosort_folder.(va1);
recordingStruct.kilosort_params.(va1).fproc = [recordingStruct.kilosort_folder.(va1) 'temp_wh.dat'];

if strcmp(recordingStruct.nProbe,'2')
recordingStruct.kilosort_params.(va2)  = ops;
recordingStruct.kilosort_params.(va2).chanMap=[default_folders.electrodeMaps, ops_chanmap{2}];
h=load([default_folders.electrodeMaps, ops_chanmap{2}]);
recordingStruct.kilosort_params.(va2).NchanTOT=length(h.chanMap);
recordingStruct.kilosort_params.(va2).fbinary=recordingStruct.dat_file_path.(va2);
recordingStruct.kilosort_params.(va2).root  = recordingStruct.data_folder;
recordingStruct.kilosort_params.(va2).kilosort_folder=recordingStruct.kilosort_folder.(va2);
recordingStruct.kilosort_params.(va2).fproc = [recordingStruct.kilosort_folder.(va2) 'temp_wh.dat'];
end

%save as .mat (for reference later)
save([default_folders.configFile recordingStruct.config_filename], 'recordingStruct')


