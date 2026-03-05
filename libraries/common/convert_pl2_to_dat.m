function convert_pl2_to_dat(recordingStruct)
% Convert .pl2 file to .dat file (binary file)
%
% 9/24/2018, yoon (yoonbai@utexas.edu)


%addpath(genpath('../Matlab Offline Files SDK/'));

pl2_filepath            = recordingStruct.pl2_file_path;
%pl2_filepath = '/Volumes/Seagate Desktop Drive/Recordings/UncertaintyFix/Expt 1/08-13-2019/tommy_08132019.pl2';
thisPath = cd;
%cd('/Volumes/share/share/users/Zoe/general_analysis/libraries/Matlab Offline Files SDK/')
[OpenedFileName, Version, Freq, Comment, Trodalness, NPW, PreThresh, SpikePeakV, SpikeADResBits, SlowPeakV, SlowADResBits, Duration, DateTime] = plx_information(pl2_filepath);
%cd(thisPath)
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


%cd('/Volumes/share/share/users/Zoe/general_analysis/libraries/Matlab Offline Files SDK/')
% get some counts
[tscounts, wfcounts, evcounts, slowcounts] = plx_info(OpenedFileName,1);
%cd(thisPath)

% tscounts, wfcounts are indexed by (unit+1,channel+1)
% tscounts(:,ch+1) is the per-unit counts for channel ch
% sum( tscounts(:,ch+1) ) is the total wfs for channel ch (all units)
% [nunits, nchannels] = size( tscounts )
% To get number of nonzero units/channels, use nnz() function

% gives actual number of units (including unsorted) and actual number of
% channels plus 1
[nunits1, nchannels1]   = size( tscounts );

num_valid_channels = nchannels1 - 1;
% make sure all channels have same sample sizes
for i = 1:num_valid_channels
    assert(slowcounts(1) == slowcounts(i), 'Different sample size detected!');
end
num_samples = slowcounts(1);
% get a/d data into a matrix, 'ad_matrix'. Rows are for channels,
% columns for samples. This follows Matlab's convention for writing binary
% files.
% NOTE: The number of samples for analog channel 0 is stored at slowcounts(1).
% Note that analog ch numbering starts at 0, not 1 in the data, but the
% 'ad_matrix' cell array is indexed by ich+1
numads = 0;
%[u,nslowchannels] = size( slowcounts );
% preallocate for speed

%ad_matrix = zeros(num_valid_channels, num_samples);
%ad_matrix = uint16(zeros(num_valid_channels, num_samples));

 ad_matrix=[];
% destination_folder      = recordingStruct.data_folder;
% dat_filename            = recordingStruct.data_file_name;
% dat_filepath            = fullfile(destination_folder, dat_filename);
% fid                     = fopen(dat_filepath,'w');
% fprintf('Writing recordings to %s\n', dat_filepath);
% %fwrite(fid, int16(ad_matrix), '*int16');
% fwrite(fid, ad_matrix, '*int16');
% fclose(fid);

%cd('/Volumes/share/share/users/Zoe/general_analysis/libraries/Matlab Offline Files SDK/')
cd('C:\Users\avinash1598\Desktop\General Analysis New\General Analysis New\libraries\Matlab Offline Files SDK\')
new_mat = int16([]);
for channel_id = 0:num_valid_channels
    if ( slowcounts(channel_id+1) > 0 )
      % [adfreq, nad, tsad, fnad, ad_matrix(channel_id+1,:)] = plx_ad(OpenedFileName, channel_id);
       [adfreq, nad, tsad, fnad, ad_matrix(1,:)] = plx_ad(OpenedFileName, channel_id);
        %keyboard
        numads = numads + 1;

new_mat= cat(1,new_mat,int16(ad_matrix));
    end
end

destination_folder      = recordingStruct.data_folder;
dat_filename            = recordingStruct.data_file_name;
dat_filepath            = fullfile(destination_folder, dat_filename);
fid                     = fopen(dat_filepath,'w');
fprintf('Writing recordings to %s\n', dat_filepath);
fwrite(fid, new_mat, '*int16');
%fwrite(fid, ad_matrix, '*int16');
fclose(fid);

