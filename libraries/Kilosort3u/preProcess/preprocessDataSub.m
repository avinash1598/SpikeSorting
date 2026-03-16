function rez = preprocessDataSub(ops, NCHANRAW)
% this function takes an ops struct, which contains all the Kilosort2 settings and file paths
% and creates a new binary file of preprocessed data, logging new variables into rez.
% The following steps are applied:
% 1) conversion to float32;
% 2) common median subtraction;
% 3) bandpass filtering;
% 4) channel whitening;
% 5) scaling to int16 values

% track git repo(s) with new utility (see <kilosortBasePath>/utils/gitStatus.m)
if getOr(ops, 'useGit', 0)
    ops = gitStatus(ops);
end

tic;
ops.nt0 	  = getOr(ops, {'nt0'}, 61); % number of time samples for the templates (has to be <=81 due to GPU shared memory)
ops.nt0min  = getOr(ops, 'nt0min', ceil(20 * ops.nt0/61)); % time sample where the negative peak should be aligned

NT       = ops.NT ; % number of timepoints per batch
NchanTOT = ops.NchanTOT; % total number of channels in the raw binary file, including dead, auxiliary etc
NchanRaw = NCHANRAW; % ops.NchanRaw; % TODO: change ops.NchanRaw;

bytes       = get_file_size(ops.fbinary); % size in bytes of raw binary
nTimepoints = floor(bytes/NchanRaw/2); % number of total timepoints
ops.tstart  = ceil(ops.trange(1) * ops.fs); % starting timepoint for processing data segment
ops.tend    = min(nTimepoints, ceil(ops.trange(2) * ops.fs)); % ending timepoint
ops.sampsToRead = ops.tend-ops.tstart; % total number of samples to read
%ops.twind = ops.tstart * NchanTOT*2; % skip this many bytes at the start

Nbatch      = ceil(ops.sampsToRead /NT); % number of data batches
ops.Nbatch = Nbatch;
ops.batchStd=zeros(ops.Nbatch,1);

[chanMap, xc, yc, kcoords, NchanTOTdefault] = loadChanMap(ops.chanMap); % function to load channel map file
ops.NchanTOT = getOr(ops, 'NchanTOT', NchanTOTdefault); % if NchanTOT was left empty, then overwrite with the default

ops.igood = true(size(chanMap));

ops.Nchan = numel(chanMap); % total number of good channels that we will spike sort
ops.Nfilt = getOr(ops, 'nfilt_factor', 4) * ops.Nchan; % upper bound on the number of templates we can have
ops.CAR=0;

%matrix for spatial upsampling -- JOM
SUmat=zeros(2*NchanRaw+1,NchanRaw);
h=convmtx([1 4 1],NchanRaw);
h=h(:,2:end-1);
%h(1,1)=5;
%h(end,end)=5;
SUmat(1,1)=2/3;
SUmat(end,end)=2/3;
SUmat(2:2:end-1,:)=h/6;
SUmat(3:2:end-1,:)=convmtx([2 2],NchanRaw-1)/4;
ops.SUmat=SUmat;

%---- JOM make a kernel for initial spike detection and alignment
ops.upN=11;
ops.nsK=7;
ops.upD=4;

x=cumsum([zeros(1,ops.upD-1) cos(linspace(-1,1,ops.upD*(ops.nsK-2)+1)*pi/2)-0.5*sin(linspace(-1,1,ops.upD*(ops.nsK-2)+1)*pi)]);
y=reshape(x(ops.upD+1:end)-x(1:end-ops.upD),ops.upD,ops.nsK-2);
y=y./sqrt(sum(y.^2,2))*1.1;%increase a little for parameter consistency(threshold -6 --> -5)
X=zeros(ops.upN,ops.nsK);
X(1:4,2:end-1)=y([2 3 1 4],:);
X(6:2:10,1:end-2)=y(1:3,:);
X(5:2:11,3:end)=y(end:-1:1,:);

ops.upSampleKer=X;
ops.upI1=[0 0.25 0.75 0.5 0.5 0.75 0.25];
ops.upDT=[0 0 1 0 1 0 1];
ops.spikeKernel=X(1,2:end-2)';
%--- need to make sure that those PCs actually span a more limited temporal
%window (discourage wiggly PCs, shorten relevant detection interval to
%reduce overlap) --JOM
ops.templateWindow=ones(ops.nt0,1);
h=hann(22);
ops.templateWindow(1:10,1)=h(2:11,1);
h=hann(62);
ops.templateWindow(end-29:end,1)=h(32:61,1);
%---matrix for template upsampling (using this for temporal alignment of PCs) --JOM
ops.TUmat=zeros(2*ops.nt0-1,ops.nt0);
h=convmtx([1 4 1],ops.nt0);
h=h(:,2:end-1);
h(1,1)=5;
h(end,end)=5;
ops.TUmat(1:2:end,:)=h/6;
ops.TUmat(2:2:end,:)=convmtx([2 2],ops.nt0-1)/4;
ops.tAlignKer=zeros(25,2*ops.nt0-1);
ops.tAlignLag=zeros(25,1);
ops.tAlignKer(1,2*ops.nt0min-8:2*ops.nt0min+8)=hann(17)/8;
ops.tAlignLag(1,1)=13;
for j=1:6
    ops.tAlignKer(4*j,2*ops.nt0min-9-j:2*ops.nt0min+7-j)=hann(17)/8;
    ops.tAlignKer(4*j+1,2*ops.nt0min-9+j:2*ops.nt0min+7+j)=hann(17)/8;
    ops.tAlignLag(4*j,1)=-2*j+13;
    ops.tAlignLag(4*j+1,1)=2*j+13;
end
for j=1:6
    ops.tAlignKer(4*j-2,2*ops.nt0min-8-j:2*ops.nt0min+7-j)=hann(16)/7.5;
    ops.tAlignKer(4*j-1,2*ops.nt0min-9+j:2*ops.nt0min+6+j)=hann(16)/7.5;
    ops.tAlignLag(4*j-2,1)=-2*j+14;
    ops.tAlignLag(4*j-1,1)=2*j+12;
end
ops.tAlignKer=ops.tAlignKer*ops.TUmat;
%---

rez.ops         = ops; % memorize ops

rez.xc = xc; % for historical reasons, make all these copies of the channel coordinates
rez.yc = yc;
rez.xcoords = xc;
rez.ycoords = yc;
% rez.connected   = connected;
rez.ops.chanMap = chanMap;
rez.ops.kcoords = kcoords;


NTbuff      = NT + 3*ops.ntbuff; % we need buffers on both sides for filtering

rez.ops.Nbatch = Nbatch;
rez.ops.NTbuff = NTbuff;
rez.ops.chanMap = chanMap;

rez.ops.NchanRaw = NCHANRAW;




fprintf('Time %3.0fs. Computing whitening matrix.. \n', toc);

% this requires removing bad channels first
Wrot = get_whitening_matrix(rez); % outputs a rotation matrix (Nchan by Nchan) which whitens the zero-timelag covariance of the data
% Wrot = gpuArray.eye(size(Wrot,1), 'single');
% Wrot = diag(Wrot);

fprintf('Time %3.0fs. Loading raw data and applying filters... \n', toc);

fid         = fopen(ops.fbinary, 'r'); % open for reading raw data
if fid<3
    error('Could not open %s for reading.',ops.fbinary);
end
fidW        = fopen(ops.fproc,   'w+'); % open for writing processed data
if fidW<3
    error('Could not open %s for writing.',ops.fproc);    
end

% weights to combine batches at the edge
w_edge = linspace(0, 1, ops.ntbuff)';
ntb = ops.ntbuff;
datr_prev = gpuArray.zeros(ntb, NchanRaw, 'single');

for ibatch = 1:Nbatch
    % we'll create a binary file of batches of NT samples, which overlap consecutively on ops.ntbuff samples
    % in addition to that, we'll read another ops.ntbuff samples from before and after, to have as buffers for filtering
    offset = max(0, ops.tstart * NchanRaw*2 + 2*NchanRaw*(NT * (ibatch-1) - ntb)); % number of samples to start reading at.
    
    fseek(fid, offset, 'bof'); % fseek to batch start in raw file

    buff = fread(fid, [NchanRaw NTbuff], '*int16'); % read and reshape. Assumes int16 data (which should perhaps change to an option)
    if isempty(buff)
        break; % this shouldn't really happen, unless we counted data batches wrong
    end
    nsampcurr = size(buff,2); % how many time samples the current batch has
    if nsampcurr<NTbuff
        buff(:, nsampcurr+1:NTbuff) = repmat(buff(:,nsampcurr), 1, NTbuff-nsampcurr); % pad with zeros, if this is the last batch
    end
    if offset==0
        bpad = repmat(buff(:,1), 1, ntb);
        buff = cat(2, bpad, buff(:, 1:NTbuff-ntb)); % The very first batch has no pre-buffer, and has to be treated separately
    end
    
    datr    = gpufilter(buff, ops, 1:NchanRaw); % apply filters and median subtraction
    
%     datr(ntb + [1:ntb], :) = datr_prev;
    datr(ntb + [1:ntb], :) = w_edge .* datr(ntb + [1:ntb], :) +...
        (1 - w_edge) .* datr_prev;
   
    datr_prev = datr(ntb +NT + [1:ops.ntbuff], :);
    datr    = datr(ntb + (1:NT),:); % remove timepoints used as buffers
   
    datr    = datr * Wrot * SUmat'; % whiten the data and scale by 200 for int16 range
    rez.ops.batchStd(ibatch,1)=std(datr,1,'all');
    datcpu  = gather(int16(datr')); % convert to int16, and gather on the CPU side
    count = fwrite(fidW, datcpu, 'int16'); % write this batch to binary file
    if count~=numel(datcpu)
        error('Error writing batch %g to %s. Check available disk space.',ibatch,ops.fproc);
    end
end
fclose(fidW); % close the files
fclose(fid);

rez.ops.goodbatch=(rez.ops.batchStd<mean(rez.ops.batchStd)+3*std(rez.ops.batchStd));

rez.Wrot    = gather(Wrot); % gather the whitening matrix as a CPU variable

fprintf('Time %3.0fs. Finished preprocessing %d batches. \n', toc, Nbatch);

rez.temp.Nbatch = Nbatch;
