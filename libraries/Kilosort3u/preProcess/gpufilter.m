function datr = gpufilter(buff, ops, chanMap)
% filter this batch of data after common average referencing with the
% median
% buff is timepoints by channels
% chanMap are indices of the channels to be kep
% ops.fs and ops.fshigh are sampling and high-pass frequencies respectively
% if ops.fslow is present, it is used as low-pass frequency (discouraged)

% set up the parameters of the filter
if isfield(ops,'fslow')&&ops.fslow<ops.fs/2
    [b1, a1] = butter(3, [ops.fshigh/ops.fs,ops.fslow/ops.fs]*2, 'bandpass'); % butterworth filter with only 3 nodes (otherwise it's unstable for float32)
else
    [b1, a1] = butter(3, ops.fshigh/ops.fs*2, 'high'); % the default is to only do high-pass filtering at 150Hz
end

dataRAW = gpuArray(buff); % move int16 data to GPU
dataRAW = dataRAW';
dataRAW = single(dataRAW); % convert to float32 so GPU operations are fast
dataRAW = dataRAW(:, chanMap); % subsample only good channels

% subtract the mean from each channel
dataRAW = dataRAW - mean(dataRAW, 1); % subtract mean of each channel

% CAR, common average referencing by median
if getOr(ops, 'CAR', 1)
    hKer=hanning(21)/10;%only concern about slow fluctuations here
    dataRawC=conv(median(dataRAW, 2),hKer(2:end-1),'full');
    dataRawC(10:18,1)=dataRawC(10:18,1)+dataRawC(9:-1:1,1);
    dataRawC(end-17:end-9,1)=dataRawC(end-17:end-9,1)+dataRawC(end:-1:end-8,1);
    dataRAW = dataRAW - dataRawC(10:end-9); % subtract median across channels
end

% next four lines should be equivalent to filtfilt (which cannot be used because it requires float64)
datr = filter(b1, a1, dataRAW); % causal forward filter
datr = flipud(datr); % reverse time
datr = filter(b1, a1, datr); % causal forward filter again
datr = flipud(datr); % reverse time back
