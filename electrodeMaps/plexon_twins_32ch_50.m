%  create a channel map file

Nchannels                   = 64;
connected                   = true(Nchannels, 1);
chanMap                     = 1:Nchannels;
chanMap0ind                 = chanMap - 1; % if first channel ID is 0

numShanks       = 2;

%%%%%%%
% horizontal distances
xcoords         = [zeros(Nchannels/numShanks, 1) ; 10000 * ones(Nchannels/numShanks,1)];
xcoords         = xcoords(:);

% vertical distances ( channel id 0: closest to headstage)
y_space         = 50; % micrometers
% chanMap          (1 thru 32) x 2
ycoords         = [(0:Nchannels/numShanks-1)' * y_space; (0:Nchannels/numShanks-1)' * y_space;];
ycoords         = ycoords(:);


kcoords         = ones(Nchannels,1); % grouping of channels (i.e. tetrode groups)

save('plexon_twins_32ch_50.mat', ...
    'chanMap','connected', 'xcoords', 'ycoords', 'kcoords', 'chanMap0ind');

%%

% kcoords is used to forcefully restrict templates to channels in the same
% channel group. An option can be set in the master_file to allow a fraction 
% of all templates to span more channel groups, so that they can capture shared 
% noise across all channels. This option is

% ops.criterionNoiseChannels = 0.2; 

% if this number is less than 1, it will be treated as a fraction of the total number of clusters

% if this number is larger than 1, it will be treated as the "effective
% number" of channel groups at which to set the threshold. So if a template
% occupies more than this many channel groups, it will not be restricted to
% a single channel group. 