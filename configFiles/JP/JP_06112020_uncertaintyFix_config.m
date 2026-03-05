function recordingStruct     = JP_06112020_uncertaintyFix_config()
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


% make new struct
recordingStruct                 = struct;

%% 1. Location of recordings
RECORDINGS_DIR                  = '/home/share/users/Zoe/rig1/JP/';
EXPT_DIR                        = '06-11-2020/';
pl2_filename                    = 'JP_UncFix_06112020.pl2';

recordingStruct.data_folder             = fullfile(RECORDINGS_DIR, EXPT_DIR);
recordingStruct.data_file_extension     = '.dat';    % Data file format (will need to convert pl2 to dat)
recordingStruct.data_file_name          = [pl2_filename(1:end-4), recordingStruct.data_file_extension];
recordingStruct.pl2_file_path           = fullfile(recordingStruct.data_folder, pl2_filename);
recordingStruct.dat_file_path           = fullfile(recordingStruct.data_folder, recordingStruct.data_file_name);


%% 2. Location of trial matrix (use cell array, even for single experiments)
trialMatrix_filename                    = 'UncertaintyFix_jp_01.mat';
recordingStruct.trial_matrix_paths{1}   = fullfile(recordingStruct.data_folder, trialMatrix_filename);

trialMatrix_filename                    = 'UncertaintyFix_jp_02.mat';
recordingStruct.trial_matrix_paths{2}   = fullfile(recordingStruct.data_folder, trialMatrix_filename);

trialMatrix_filename                    = 'UncertaintyFix_jp_03.mat';
recordingStruct.trial_matrix_paths{3}   = fullfile(recordingStruct.data_folder, trialMatrix_filename);

trialMatrix_filename                    = 'UncertaintyFix_jp_04.mat';
recordingStruct.trial_matrix_paths{4}   = fullfile(recordingStruct.data_folder, trialMatrix_filename);

trialMatrix_filename                    = 'UncertaintyFix_jp_05.mat';
recordingStruct.trial_matrix_paths{5}   = fullfile(recordingStruct.data_folder, trialMatrix_filename);

trialMatrix_filename                    = 'UncertaintyFix_jp_06.mat';
recordingStruct.trial_matrix_paths{6}   = fullfile(recordingStruct.data_folder, trialMatrix_filename);

trialMatrix_filename                    = 'UncertaintyFix_jp_07.mat';
recordingStruct.trial_matrix_paths{7}   = fullfile(recordingStruct.data_folder, trialMatrix_filename);

%trialMatrix_filename                    = 'UncertaintyFix_jp_08.mat';
%recordingStruct.trial_matrix_paths{8}   = fullfile(recordingStruct.data_folder, trialMatrix_filename);

trialMatrix_filename                    = 'UncertaintyFix_jp_09.mat';
recordingStruct.trial_matrix_paths{8}   = fullfile(recordingStruct.data_folder, trialMatrix_filename);



%% 3. Location of PLDAPS logs (use cell array, even for single experiments)
PLDAPS_log{1}                           = 'jp20200611UncertaintyFix.setup1239.PDS';
recordingStruct.PLDAPS_filePaths{1}     = fullfile(recordingStruct.data_folder, PLDAPS_log{1});

PLDAPS_log{2}                           = 'jp20200611UncertaintyFix.setup1302.PDS';
recordingStruct.PLDAPS_filePaths{2}     = fullfile(recordingStruct.data_folder, PLDAPS_log{2});

PLDAPS_log{3}                           = 'jp20200611UncertaintyFix.setup1327.PDS';
recordingStruct.PLDAPS_filePaths{3}     = fullfile(recordingStruct.data_folder, PLDAPS_log{3});

PLDAPS_log{4}                           = 'jp20200611UncertaintyFix.setup1352.PDS';
recordingStruct.PLDAPS_filePaths{4}     = fullfile(recordingStruct.data_folder, PLDAPS_log{4});

PLDAPS_log{5}                           = 'jp20200611UncertaintyFix.setup1417.PDS';
recordingStruct.PLDAPS_filePaths{5}     = fullfile(recordingStruct.data_folder, PLDAPS_log{5});

PLDAPS_log{6}                           = 'jp20200611UncertaintyFix.setup1441.PDS';
recordingStruct.PLDAPS_filePaths{6}     = fullfile(recordingStruct.data_folder, PLDAPS_log{6});

PLDAPS_log{7}                           = 'jp20200611UncertaintyFix.setup1505.PDS';
recordingStruct.PLDAPS_filePaths{7}     = fullfile(recordingStruct.data_folder, PLDAPS_log{7});

%PLDAPS_log{8}                           = 'jp20200611UncertaintyFix.setup1529.PDS';
%recordingStruct.PLDAPS_filePaths{8}     = fullfile(recordingStruct.data_folder, PLDAPS_log{8});

PLDAPS_log{8}                           = 'jp20200611UncertaintyFix.setup1530.PDS';
recordingStruct.PLDAPS_filePaths{8}     = fullfile(recordingStruct.data_folder, PLDAPS_log{8});



%% 4. Experiment summary of electrode site, RF center, etc.
recordingStruct.subject          = 'jp';
recordingStruct.date             = '06112020';
recordingStruct.visual_area      = 'V1';
recordingStruct.hemisphere       = 'left';
recordingStruct.gridXY           = [13,2 ];
recordingStruct.RF_center_deg    = [2,-2 ];

% IMPORTANT: Specify name of each experiment (use cell array, even for single experiments)
recordingStruct.experiment_names{1}  = 'UncertaintyFix_1';
recordingStruct.experiment_names{2}  = 'UncertaintyFix_2';
recordingStruct.experiment_names{3}  = 'UncertaintyFix_3';
recordingStruct.experiment_names{4}  = 'UncertaintyFix_4';
recordingStruct.experiment_names{5}  = 'UncertaintyFix_5';
recordingStruct.experiment_names{6}  = 'UncertaintyFix_6';
recordingStruct.experiment_names{7}  = 'UncertaintyFix_7';
%recordingStruct.experiment_names{8}  = 'UncertaintyFix_8';
recordingStruct.experiment_names{8}  = 'UncertaintyFix_9';
%% 5. Kilosort parameters
ops.fbinary                 = recordingStruct.dat_file_path;
ops.chanMap                 = '/home/share/users/Zoe/general_analysis/electrodeMaps/plexon_32ch_50.mat';
ops.fs                      = 40000;        % sampling rate (specific to PLEXON)
ops.fshigh                  = 150;   % frequency for high pass filtering

ops.root                    = recordingStruct.data_folder;%['/home/share/recordings/rig_1/', unitStruct.subject];
ops.fbinary                 = recordingStruct.dat_file_path;%[ops.root, unitStruct.subject,'_',unitStruct.unit,'.dat']; % will be created for 'openEphys'
ops.fproc                   = [ops.root, 'temp_wh.dat']; % residual from RAM of preprocessed data

ops.trange                  = [0 Inf];%[0 Inf]; % time range to sort
ops.NchanTOT                = 32;%32; % total number of channels in your recording

% minimum firing rate on a "good" channel (0 to skip)
ops.minfr_goodchannels      = 0.1;

% threshold on projections (like in Kilosort1, can be different for last pass like [10 4])
ops.Th                      = [10 4];

% how important is the amplitude penalty (like in Kilosort1, 0 means not used, 10 is average, 50 is a lot)
ops.lam                     = 10;

% splitting a cluster at the end requires at least this much isolation for each sub-cluster (max = 1)
ops.AUCsplit                = 0.9;

% minimum spike rate (Hz), if a cluster falls below this for too long it gets removed
ops.minFR                   = 1/50;

% number of samples to average over (annealed from first to second value)
ops.momentum                = [20 400];

% spatial constant in um for computing residual variance of spike
ops.sigmaMask               = 30;

% threshold crossings for pre-clustering (in PCA projection space)
ops.ThPre = 8;
%% danger, changing these settings can lead to fatal errors
% options for determining PCs
ops.spkTh                   = -6;      % spike threshold in standard deviations (-6)
ops.reorder                 = 1;       % whether to reorder batches for drift correction.
ops.nskip                   = 25;  % how many batches to skip for determining spike PCs
ops.nfilt_factor            = 4; % max number of clusters per good channel (even temporary ones)
ops.ntbuff                  = 64;    % samples of symmetrical buffer for whitening and spike detection
ops.NT                      = 64*1024+ ops.ntbuff; % must be multiple of 32 + ntbuff. This is the batch size (try decreasing if out of memory).
ops.whiteningRange          = 32; % number of channels to use for whitening each channel
ops.nSkipCov                = 25; % compute whitening matrix from every N-th batch
ops.scaleproc               = 200;   % int16 scaling of whitened data
ops.nPCs                    = 3; % how many PCs to project the spikes into
ops.useRAM                  = 0; % not yet available
ops.GPU                     = 1; % has to be 1, no CPU version yet, sorry

recordingStruct.kilosort_params   = ops;

