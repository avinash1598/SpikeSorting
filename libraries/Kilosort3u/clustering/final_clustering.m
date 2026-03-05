function rez1 = final_clustering(rez, tF, st3)

wPCA  = rez.wPCA;
wTEMP  = rez.wTEMP;

iC = rez.iC;
ops = rez.ops;

%upsampled PCs --JOM
uPCA=ops.TUmat*wPCA;
%normalize
uPCA=uPCA./sqrt(sum(uPCA.^2,1));
%want to quantify temporal shifts
% energy of relevant part (mean of signed energy)
uPCE=ops.tAlignKer*wPCA;
% uPCE=sum((uPCA(ops.nt0min:3*ops.nt0min-4,:).^2.*ops.tAlignKer),1);
% tPCE=(-ops.nt0min+2:ops.nt0min-2)*(uPCA(ops.nt0min:3*ops.nt0min-4,:).*...
%     abs(uPCA(ops.nt0min:3*ops.nt0min-4,:)).*ops.tAlignKer);
% dtPCA=-(tPCE./uPCE/2)';%how much of a temporal shift (of the window) is needed (frames)
%dtPCA=gpuArray(dtPCA);
%---
%make a lookup table for interpolated PCs (take upsampled PCs and then use for regular PCs)
wrollU = zeros(size(wPCA,2),size(wPCA,2),21);
%uPCA=gpuArray(uPCA);
tlag = linspace(-6,6,25);
for j = 1:length(tlag)
    h=mod(tlag(j),1);
    h0=floor(tlag(j));
    %want to multiply from right side
    wrollU(:,:,j) = (((1-h)*circshift(uPCA, h0, 1)+h*circshift(uPCA, h0+1, 1))' * uPCA)';
end


% wroll = [];
% tlag = [-2, -1, 1, 2];
% for j = 1:length(tlag)
%     wroll(:,:,j) = circshift(wPCA, tlag(j), 1)' * wPCA;
% end

wroll = [];
tlag = [-2, -1, 1, 2];
dB = 0.1*[0, -1, 1];
for i=1:3
    if i>1
        h=wPCA+dB(i)*ops.templateWindow./sqrt(sum((wPCA+dB(i)*ops.templateWindow).^2,1));
        wroll(:,:,i-1) = h' * wPCA;
    end
    for j = 1:length(tlag)
        h=wPCA+dB(i)*ops.templateWindow./sqrt(sum((wPCA+dB(i)*ops.templateWindow).^2,1));
        wroll(:,:,j+(i-1)*4+2) = circshift(h, tlag(j), 1)' * wPCA;
    end
end

%% split templates into batches
rmin = 0.6;
nlow = 100;
n0 = 0;
use_CCG = 1;

Nchan = rez.ops.Nchan;
Nk = size(iC,2);
yunq = unique(rez.yc);

ktid = int32(st3(:,2));

% uweigh = abs(rez.U(:,:,1));
% uweigh = uweigh ./ sum(uweigh,1);
% Let's do an energy-based weighting instead; at least that would be
% guaranteed to be positive, and I'd rather use biased spatial position estimates than eventually being completely off. 
% Also, we were using spatial upsampling here, distributing the energy and reducing the error --- JOM
uweigh = sum(rez.U(:,:,:).^2,3);
uweigh = uweigh ./ sum(uweigh,1);
ycup = sum(uweigh .* rez.yc, 1);
%reduce a periodic bias and encourage interpolation? --- JOM
ycup=ycup+0.5*sin(ycup*2*pi)/(2*pi);
%nothing to do for xcup (all zero in linear probe) --- JOM
xcup = sum(uweigh .* rez.xc, 1);
% not sure what these are used for, anyway; why do we need an interpolated channel
% optimized for each unit?


Nfilt =  size(rez.W,2);
dWU = gpuArray.zeros(ops.nt0, ops.Nchan, Nfilt, 'double');
for j = 1:Nfilt
    dWU(:,:,j) = rez.mu(j) * squeeze(rez.W(:, j, :)) * squeeze(rez.U(:, j, :))';
end


ops = rez.ops;
NchanNear   = 8;% min(ops.Nchan, 16);

[iC, mask, C2C] = getClosestChannels(rez, ops.sigmaMask, NchanNear);


[~, iW] = max(abs(dWU(ops.nt0min, :, :)), [], 2);
iW = int32(squeeze(iW));

iC = gather(iC(:,iW));
%%
ss = double(st3(:,1)) / ops.fs;

dmin = rez.ops.dmin;
ycenter = (min(rez.yc) + dmin-1):(2*dmin):(max(rez.yc)+dmin+1);
dminx = rez.ops.dminx;
xcenter = (min(rez.xc) + dminx-1):(2*dminx):(max(rez.xc)+dminx+1);
[xcenter, ycenter] = meshgrid(xcenter, ycenter);
xcenter = xcenter(:);
ycenter = ycenter(:);

Wpca = zeros(6, Nchan, 1000, 'single');
nst = numel(ktid);
hid = zeros(nst,1 , 'int32');

xy = zeros(nst, 2);

tic
for j = 1:numel(ycenter)
    if rem(j,5)==1
        fprintf('time %2.2f, GROUP %d/%d, units %d \n', toc, j, numel(ycenter), n0)    
    end
    y0 = ycenter(j);
    x0 = xcenter(j);    
    xchan = (abs(ycup - y0) < dmin) & (abs(xcup - x0) < dminx);
    
    itemp = find(xchan);
        
    tin = ismember(ktid, itemp);
    
    if sum(tin)<1
        continue;
    end
    
    pid = ktid(tin);
    data = tF(tin, :, :);

    %--- JOM --- align spikes
    %need to align the 3 most significant, consecutive channels (due to
    %spatial upsampling)
    h=sq(sum(data.^2,2));
    [~,h0]=max(h(:,1:end-2)+h(:,2:end-1)+h(:,3:end),[],2);
    dt=zeros(size(h0));
    for q=1:max(h0)
        [~,dt0]=min(uPCE*sq(sum(data(h0==q,:,q:q+2),3))',[],1);
        dt(h0==q,1)=ops.tAlignLag(dt0);
    end
    %perform alignment
    for h=[1:12 14:25]
        for q=1:size(tF,3)
            data(dt==h,:,q)=data(dt==h,:,q)*wrollU(:,:,h);
        end
    end
    %---
    
    ich = unique(iC(:, itemp));
%     ch_min = ich(1)-1;
%     ch_max = ich(end);
    
    nsp = size(data,1);
    dd = zeros(nsp, 6,  numel(ich),  'single');
    for k = 1:length(itemp)
        ix = pid==itemp(k);
        [~,ia,ib] = intersect(iC(:,itemp(k)), ich);
        dd(ix, :, ib) = data(ix,:,ia);
    end
    xy(tin, :) =  spike_position(dd, wPCA, wTEMP, rez.xc(ich), rez.yc(ich));

    kid = run_pursuit(dd, nlow, rmin, n0, wroll, ss(tin), use_CCG);
    
    [~, ~, kid] = unique(kid);
    nmax = max(kid);
    for t = 1:nmax
        h=sq(mean(dd(kid==t,:,:),1));
        h=gather(h);
        % want to avoid finding clusters with a wrong sign -- test for sign weighted energy ---JOM
        %need to align the 3 most significant, consecutive channels (due to
        %spatial upsampling)
        %[~,h0]=max(sum(h(:,1:end-2).^2+h(:,2:end-1).^2+h(:,3:end).^2,1),[],2);
        %--- JOM --- align spikes
        %[~,dt]=min(uPCE*sum(h(:,h0:h0+2),2),[],1);
        %perform alignment
        %h=wrollU(:,:,ops.tAlignLag(dt))'*h;
        %---
        Wpca(:, ich, t + n0) = h;
    end
    
    hid(tin) = gather(kid + n0);
    n0 = n0 + nmax;
end
Wpca = Wpca(:,:,1:n0);
toc
%%

rez.xy = xy;

clust_good = check_clusters(hid, ss, .2);
sum(clust_good)

% waveform length was hardcoded at 61. Should be parametric, w/min index for consistent trough polarity
rez.W = zeros(ops.nt0,   0,3, 'single');
rez.U = zeros(ops.Nchan, 0,3, 'single');
rez.mu = zeros(1,0, 'single');
% for  t = 1:n0
%     dWU = wPCA * gpuArray(Wpca(:,:,t));
%     [w,s,u] = svdecon(dWU);
%     wsign = -sign(w(ops.nt0min+1, 1));
%     rez.W(:,t,:) = wsign * w(:,1:3);
%     rez.U(:,t,:) = wsign * u(:,1:3) * s(1:3,1:3);
%     rez.mu(t) = sum(sum(rez.U(:,t,:).^2))^.5;
%     rez.U(:,t,:) = rez.U(:,t,:) / rez.mu(t);
% end
for  t = 1:n0
    dWU = wPCA * gpuArray(Wpca(:,:,t));
    [w,s,u] = svdecon(dWU);
    %need to do a better normalization --- JOM
    wsign=sum(w(:,1:3).^3,1);
    %rez.wE(:,t,:) = gather(-abs(wsign));
    wsign=sign(wsign);
    %wsign = -sign(w(21,1));minFR
    rez.W(:,t,:) = gather(-wsign.*w(:,1:3));
    rez.U(:,t,:) = gather(-wsign.*u(:,1:3) * s(1:3,1:3));
    %--- may want to penalize low sign weighted energy?
    %--- would need to make rez.U larger, in that case?
    rez.mu(t) = sum(sum(rez.U(:,t,:).^2))^.5;
    %rez.mu(t) = gather(sum(sum(max(rez.U(:,t,:).^2-0.1,0)))^.5);
    rez.U(:,t,:) = rez.U(:,t,:) / rez.mu(t);
end

%%
%don't like this definition of amplitude. Would want to subtract a median squared signal and clip at zero --- JOM
%amps = sq(sum(max(tF.^2-prctile(tF.^2,33,[2 3]),0),[2 3]).^.5);
%did the rescaling already, so I can use this one: --JOM
amps = sq(sum(sum(tF.^2,2),3)).^.5;


rez1 = rez;
rez1.st3 = st3;
rez1.st3(:,1) = rez1.st3(:,1); % +  ops.ntbuff;
rez1.st3(:,2) = hid;
rez1.st3(:,3) = amps;


rez1.cProj = [];
rez1.iNeigh = [];
rez1.cProjPC = [];
rez1.iNeighPC = [];
% rez1.st3(:,1) = rez1.st3(:,1); % - 30000 * 2000;

rez1.U = permute(Wpca, [2,3,1]);

rez1.mu = sum(sum(rez1.U.^2, 1),3).^.5;
rez1.U = rez1.U ./ rez1.mu;
rez1.mu = rez1.mu(:);

rez1.W = reshape(rez.wPCA, [ops.nt0, 1, 6]);
rez1.W = repmat(rez1.W, [1, n0, 1]);
rez1.est_contam_rate = ones(n0,1);

