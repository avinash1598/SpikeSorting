function clips = get_SpikeSample(dataRAW, row, col, ops, dc, flag)
% given a batch of data (time by channels), and some time (row) and channel (col) indices for spikes, 
% this function returns the 1D time clips of voltage around those spike times

[nT, nChan] = size(dataRAW);

%upsample and realign --- JOM ---
% times around the peak to consider
dt = [1:ops.nsK] + ops.nt0min- floor(ops.nsK/2);

if nargin<6 || flag == 0
    dt = -ops.nt0min + dt; % the negativity is expected at nt0min, so we align the detected peaks there
end

% temporal indices (awkward way to index into full matrix of data)
indsT = row' + dt'; % broadcasting
indsC = col' + dc';

indsC(indsC<1)     = 1; % anything that's out of bounds just gets set to the limit
indsC(indsC>nChan) = nChan; % only needed for channels not time (due to time buffer)

indsT = permute(indsT, [1 3 2]);
indsC = permute(indsC, [3 1 2]);
ix = indsT + (indsC-1) * nT; % believe it or not, these indices grab just the right timesamples for our spikes

% grab the data and reshape it appropriately (time samples  by channels by num spikes)
% further convert to indices for interpolation
[~,iDT] = max(sq(sum(reshape((ops.upSampleKer*reshape(dataRAW(ix), numel(dt), numel(dc)*numel(row))).^2,...
    ops.upN,numel(dc),numel(row)),2)),[],1);
%only take spikes that do not shift a lot (otherwise likely garbage...)
goodDT=iDT<ops.upN-3;
row=row(goodDT)+ops.upDT(iDT(goodDT))';
col=col(goodDT);
I1=ops.upI1(iDT(goodDT));

%---

% times around the peak to consider
dt = [0:ops.nt0-1];

if nargin<6 || flag == 0
    dt = -ops.nt0min + dt; % the negativity is expected at nt0min, so we align the detected peaks there
end

% temporal indices (awkward way to index into full matrix of data)
indsT = row' + dt'; % broadcasting
indsC = col' + dc';

indsC(indsC<1)     = 1; % anything that's out of bounds just gets set to the limit
indsC(indsC>nChan) = nChan; % only needed for channels not time (due to time buffer)

indsT = permute(indsT, [1 3 2]);
indsC = permute(indsC, [3 1 2]);
ix = indsT + (indsC-1) * nT; % believe it or not, these indices grab just the right timesamples for our spikes

% grab the data and reshape it appropriately (time samples  by channels by num spikes)
% ... and interpolate! ---JOM
clips = permute(I1,[1 3 2]).*reshape(dataRAW(ix), numel(dt), numel(dc), numel(row))+...
    permute((1-I1),[1 3 2]).*reshape(dataRAW(ix+1), numel(dt), numel(dc), numel(row));
