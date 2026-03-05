function [Wrot, CC] = get_whitening_matrix(rez)
% based on a subset of the data, compute a channel whitening matrix
% this requires temporal filtering first (gpufilter)

ops = rez.ops;
Nbatch = ops.Nbatch;
twind = ops.tstart * ops.NchanRaw*2;
NchanRaw = ops.NchanRaw;
NT = ops.NT;
NTbuff = ops.NTbuff;
%chanMap = ops.chanMap;
%Nchan = rez.ops.Nchan;
%xc = rez.xc;
%yc = rez.yc;

% load data into patches, filter, compute covariance
if isfield(ops,'fslow')&&ops.fslow<ops.fs/2
    [b1, a1] = butter(3, [ops.fshigh/ops.fs,ops.fslow/ops.fs]*2, 'bandpass');
else
    [b1, a1] = butter(3, ops.fshigh/ops.fs*2, 'high');
end

fprintf('Getting channel whitening matrix... \n');
fid = fopen(ops.fbinary, 'r');
CC = gpuArray.zeros( NchanRaw,  NchanRaw, 'single'); % we'll estimate the covariance from data batches, then add to this variable


ibatch = 1;
while ibatch<=Nbatch
    offset = max(0, twind + 2*NchanRaw*((NT - ops.ntbuff) * (ibatch-1) - 2*ops.ntbuff));
    fseek(fid, offset, 'bof');
    buff = fread(fid, [NchanRaw NTbuff], '*int16');

    if isempty(buff)
        break;
    end
    nsampcurr = size(buff,2);
    if nsampcurr<NTbuff
        buff(:, nsampcurr+1:NTbuff) = repmat(buff(:,nsampcurr), 1, NTbuff-nsampcurr);
    end

    datr    = gpufilter(buff, ops, 1:rez.ops.NchanRaw); %rez.ops.chanMap apply filters and median subtraction

    CC        = CC + (datr' * datr)/NT; % sample covariance

    ibatch = ibatch + ops.nSkipCov; % skip this many batches
end
CC = CC / ceil((Nbatch-1)/ops.nSkipCov); % normalize by number of batches
fclose(fid);

% CC = diag(diag(CC));
% mu = mean(diag(CC));

% CC = gpuArray(eye(size(CC), 'single'));
% CC = CC * mu;

% xp = cat(2, rez.xc, rez.yc);
% CC = mu * (.05 + .95 * kernel2D(xp, xp, 30));

% plot(diag(CC))
%remove whitening procedure as upsampled matrix is necessarily singular
if ops.whiteningRange<Inf
    % if there are too many channels, a finite whiteningRange is more robust to noise in the estimation of the covariance
    ops.whiteningRange = min(ops.whiteningRange, NchanRaw);
    Wrot = whiteningLocal(gather(CC), (1:NchanRaw)', zeros(NchanRaw,1), ops.whiteningRange); % this function performs the same matrix inversions as below, just on subsets of channels around each channel
else
    Wrot = whiteningFromCovariance(CC);
end

%normalize variance of channels instead. Boundary channels have lower
%variance.
% h=diag(CC);
% h(1)=h(1)*3/2;
% h(2)=h(2)*6/5;
% h(end-1)=h(end-1)*6/5;
% h(end)=h(end)*3/2;
% Wrot=diag(1./(h + eps).^.5);

Wrot    = ops.scaleproc * Wrot; % scale this from unit variance to int 16 range. The default value of 200 should be fine in most (all?) situations.

fprintf('Channel-whitening matrix computed. \n');
