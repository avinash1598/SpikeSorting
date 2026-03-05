function rez = datashift2(rez, do_correction)

NrankPC = 6;
[wTEMP, wPCA, wSWE]    = extractTemplatesfromSnippets(rez, NrankPC);
rez.wTEMP = gather(wTEMP);
rez.wPCA  = gather(wPCA);
rez.wSWE  = gather(wSWE);

ops = rez.ops;

% The min and max of the y and x ranges of the channels
ymin = min(rez.yc);
ymax = max(rez.yc);
xmin = min(rez.xc);
xmax = max(rez.xc);

dmin = 2*median(diff(unique(rez.yc)));
fprintf('vertical pitch size is %d \n', dmin)
rez.ops.dmin = dmin/2;
rez.ops.yup = ymin:dmin/4:ymax; % centers of the upsampled y positions

% dminx = median(diff(unique(rez.xc)));
yunq = unique(rez.yc);
mxc = zeros(numel(yunq), 1);
for j = 1:numel(yunq)
    xc = rez.xc(rez.yc==yunq(j));
    if numel(xc)>1
       mxc(j) = median(diff(sort(xc))); 
    end
end
dminx = max(5, median(mxc));
fprintf('horizontal pitch size is %d \n', dminx)

rez.ops.dminx = dminx;
nx = round((xmax-xmin) / (dminx/2)) + 1;
rez.ops.xup = linspace(xmin, xmax, nx); % centers of the upsampled x positions
disp(rez.ops.xup) 


if  getOr(rez.ops, 'nblocks', 1)==0
    rez.iorig = 1:rez.temp.Nbatch;
    return;
end



% binning width across Y (um)
dd = dmin/5;%assuming spatially upsampled data
% min and max for the range of depths
dmin = ymin - 1;
dmax  = 1 + ceil((ymax-dmin)/dd);
disp(dmax)


spkTh = 6; % same as the usual "template amplitude", but for the generic templates

% Extract all the spikes across the recording that are captured by the
% generic templates. Very few real spikes are missed in this way. 
[st3, rez] = standalone_detector(rez, spkTh);
%%

% detected depths
% dep = st3(:,2);
% dep = dep - dmin;

Nbatches      = rez.temp.Nbatch;
% which batch each spike is coming from
batch_id = st3(:,5); %ceil(st3(:,1)/dt);

Q=convmtx([1 2 1],30);
Q=Q(:,2:end-1);
Q(1,1)=3;
Q(end,end)=3;
% preallocate matrix of counts with 20 bins, spaced logarithmically
F0 = zeros(dmax, 30, Nbatches);
%remove outliers ---JOM
a=sparse(ceil(st3(:,1)/4000),ones(size(st3,1),1),ones(size(st3,1),1));
a=a(1:end-2)/2+a(2:end-1)+a(3:end)/2;
aN=floor(size(a,1)/100)*100;
aX=repmat(reshape(mean(median(reshape(full(a(1:aN)),10,10,aN/100),2),1),aN/100,1),1,101);
aX=median(reshape(aX(1:aN+100),aN/100+1,100),2);
aX=8*repelem(aX,[50,ones(1,aN/100-100),51,zeros(1,99)]);
aq=[a(1); a; a(end)]>repelem(aX,[101 100*ones(1,size(aX,1)-2) mod(size(a,1),100)+1]);
batch_id(aq(max(ceil(st3(:,1)/4000-1),1)))=0;
%---
for t = 1:Nbatches
    % find spikes in this batch
    ix = find(batch_id==t);
    
    % subtract offset
    dep = st3(ix,2) - dmin;
    
    % amplitude bin relative to the minimum possible value
    amp = log10(min(69, st3(ix,3))) - log10(spkTh);
    
    % normalization by maximum possible value
    amp = amp / (log10(70) - log10(spkTh));
    
    % multiply by 20 to distribute a [0,1] variable into 20 bins
    % sparse is very useful here to do this binning quickly
    % adding a periodic warping here to encourage a more uniform coverage --- JOM +0.5*sin(2*pi*dep/dd/5)
    M = sparse(ceil(dep/dd), ceil(1e-5 + amp * 30), ones(numel(ix), 1), dmax, 30);    
    
    % the counts themselves are taken on a logarithmic scale (some neurons
    % fire too much!) --- also want to smooth traces and ignore single spikes. JOM
    F0(:, :, t) = log2(max(M*Q,2)-1);
end

%amplitude alignment(general warping) -- want zero average modulation when correlating --- JOM
dmaxCh=floor(dmax/5);
NormAmp=cumsum(sq(sum(reshape(F0(1:dmaxCh*5,:,:),5,dmaxCh,30,Nbatches),[2 4])),2);
NormAmp=NormAmp./NormAmp(:,end);
NormAmpAll=sum(NormAmp,1)./sum(NormAmp(:,end),1);
NormAmpAll=interp1(0:30,[0 NormAmpAll],0:0.25:30);
NormAmpConv=zeros(5,30);
for i=1:5
    %penalize large shifts (find indices of best match)
    [~,NormAmpConv(i,:)]=min((NormAmp(i,:)-NormAmpAll').^2+0.00001*abs(((1:30)-(0:0.25:30)').^3),[],1);
end
NormAmpConv=min(max(cat(2,zeros(5,1),NormAmpConv-1)/4,0),30);%indices of corresponding normalized rate profile
hL=linspace(0,30,22);
NormAmpConv=interp1(0:30,NormAmpConv',hL)';

FC=cat(2,zeros(dmax,1,Nbatches),cumsum(F0,2));
Fnew = zeros(dmax, 20, Nbatches);
hT=hann(21);
hT=permute(hT(3:end-2,1),[3 2 1]);
for t = 1:Nbatches
    for i = 4:dmax-4%ignore/smooth boundary conditions
        %shift indices to corresponding normalized values
        h=interp1(0:30,FC(i,:,t),NormAmpConv(mod(i-1,5)+1,:));
        if t>8 && t<Nbatches-8
            Fnew(i,:,t-8:t+8)=Fnew(i,:,t-8:t+8)+hT.*(h(1,3:end)-h(1,1:end-2));
        else
            Fnew(i,:,max(t-8,1):min(t+8,Nbatches))=Fnew(i,:,max(t-8,1):min(t+8,Nbatches))+...
                hT(1,1,max(10-t,1):min(Nbatches-t+9,17)).*(h(1,3:end)-h(1,1:end-2));
        end
    end
end
% need to average or sum across one electrode cycle --- above correction not sufficient --- JOM
Fnew=Fnew+circshift(Fnew,1,1)+circshift(Fnew,2,1)+circshift(Fnew,-1,1)+circshift(Fnew,-2,1);
%longer - timescale connections
FX = zeros(dmax, 20, Nbatches);
if Nbatches>600
    hT=[50,150,300];
elseif Nbatches>300
    hT=[50,150];
elseif Nbatches>100
    hT=[50];
else
    hT=[];
end
for t=1:length(hT)
    for i=1:3
        FX(i+1:end-i,:,hT(t)+1:end-hT(t))=FX(i+1:end-i,:,hT(t)+1:end-hT(t))+...
            min(Fnew(1:end-2*i,:,1:end-2*hT(t)),Fnew(2*i+1:end,:,2*hT(t)+1:end))+...
            min(Fnew(1+2*i:end,:,1:end-2*hT(t)),Fnew(1:end-2*i,:,2*hT(t)+1:end));
    end
end

%%
% determine registration offsets
ysamp = dmin + dd * [1:dmax] - dd/2;
%[imin,yblk, F0, F0m] = align_block2(F, ysamp, ops.nblocks);+floor(dmax/10)-floor(dmax/10)
yq= dmin + dd * [1 (dmax-1)/2 dmax] - dd/2;

%let's not mess with the align function, but its output is way too noisy.
%try a multi-alignment with a sliding window (may not be necessary, but I
%don't trust the generality of this alignment function)
dBatch=50;
iMat=cell(3,1);
imin=zeros(Nbatches,3);
for hN=1:3
    if hN==1
        %tapering (use hann window, left side)
        hT=zeros(dmax+1,1)+0.05;
        hT(1:floor(dmax/2))=0.95*hann(floor(dmax/2))+0.05;
        F=diff(cat(1,zeros(1,20,Nbatches),3*Fnew+FX).*hT,1,1);
    elseif hN==2
        %tapering (use hann window)
        hT=0.95*hann(dmax+1)+0.05;
        F=diff(cat(1,zeros(1,20,Nbatches),3*Fnew+FX).*hT,1,1);
    else
        %tapering (use hann window, right side)
        hT=zeros(dmax+1,1)+0.05;
        hT(end-floor(dmax/2)+1:end)=0.95*hann(floor(dmax/2))+0.05;
        F=diff(cat(1,zeros(1,20,Nbatches),3*Fnew+FX).*hT,1,1);
    end
    iMat{hN}=zeros(Nbatches,10);
    for i=1:10
        [imin0,~, ~, ~] = align_block2(F(:,:,(1:10*dBatch+(i-1)*dBatch)), ysamp, ops.nblocks);
        h=diff([0;imin0]);
        h(abs(h)>3)=0;
        h=cumsum(h);
        if i==1
            iMat{hN}(1:10*dBatch,1)=h;
        else
            h=h-median(h(1:end-dBatch,1)-iMat{hN}(1:10*dBatch+(i-2)*dBatch,i-1),1);
            iMat{hN}(1:10*dBatch+(i-1)*dBatch,i)=h;
        end
    end
    for i=11:floor(Nbatches/dBatch)-10
        [imin0,~, ~, ~] = align_block2(F(:,:,(i-11)*dBatch+1:(i+9)*dBatch), ysamp, ops.nblocks);
        h=diff([0;imin0]);
        h(abs(h)>3)=0;
        h=cumsum(h);
        h=h-median(cat(1,h(1:end-dBatch,1)-iMat{hN}((i-11)*dBatch+1:(i+8)*dBatch,mod(i-2,10)+1),...
            h(1:end-2*dBatch,1)-iMat{hN}((i-11)*dBatch+1:(i+7)*dBatch,mod(i-3,10)+1),...
            h(1:end-3*dBatch,1)-iMat{hN}((i-11)*dBatch+1:(i+6)*dBatch,mod(i-4,10)+1)),1);
        iMat{hN}((i-6)*dBatch+1:(i+9)*dBatch,mod(i-1,10)+1)=h(5*dBatch+1:end,1);
    end
    for i=floor(Nbatches/dBatch)-9:floor(Nbatches/dBatch)
        [imin0,~, ~, ~] = align_block2(F(:,:,(i-11)*dBatch+1:end), ysamp, ops.nblocks);
        h=diff([0;imin0]);
        h(abs(h)>3)=0;
        h=cumsum(h);
        if i==floor(Nbatches/dBatch)-9
            h=h-median(h(1:19*dBatch,1)-iMat{hN}((i-11)*dBatch+1:(i+8)*dBatch,mod(i-2,10)+1),1);
        else
            h=h-median(h(1:end,1)-iMat{hN}((i-11)*dBatch+1:end,mod(i-2,10)+1),1);
        end
        iMat{hN}((i-6)*dBatch+1:end,mod(i-1,10)+1)=h(5*dBatch+1:end,1);
    end
    imin(:,hN)=median(iMat{hN},2);
end

% if isfield(rez, 'F0')
%     d0 = align_pairs(rez.F0, F0);
%     % concatenate the shifts
%     imin = imin - d0;
% end

%%
if getOr(ops, 'fig', 1)  
    figure;
    set(gcf, 'Color', 'w')
    
    % plot the shift trace in um
    plot(imin(:,1) * dd,'r-','LineWidth',2)
    hold on
    plot(imin(:,3) * dd,'b-','LineWidth',2)
    plot(imin(:,2) * dd,'k-','LineWidth',2)
    plot(iMat{1} * dd,'r-')
    plot(iMat{3} * dd,'b-')
    plot(iMat{2} * dd,'k-')
    box off
    xlabel('batch number')
    ylabel('drift (um)')
    title('Estimated drift traces')
    drawnow
    print(gcf,[rez.ops.kilosort_folder 'Driftmap.png'],'-dpng')
    close(gcf)

    figure;
    set(gcf, 'Color', 'w')
    % raster plot of all spikes at their original depths
    st_shift = st3(:,2); %+ imin(batch_id)' * dd;
    for j = spkTh:100
        % for each amplitude bin, plot all the spikes of that size in the
        % same shade of gray
        ix = floor(st3(1:max(spkTh+10-j,1):end, 3)*2)==j; % the amplitudes are rounded to integers
        plot(st3(ix, 1)/ops.fs, st_shift(ix), '.', 'color', [1 1 1] * max(0, 1-j/40)) % the marker color here has been carefully tuned
        hold on
    end
    axis tight
    box off

    xlabel('time (sec)')
    ylabel('spike position (um)')
    title('Drift map')
    print(gcf,[rez.ops.kilosort_folder 'SpikeHist.png'],'-dpng')
    close(gcf)
    
    %dati=dat(:,mod((1:ops.Nchan)+floor(shiftsI)-1,ops.Nchan)+1).*(1-mod(shiftsI,1))+dat(:,mod((1:ops.Nchan)+ceil(shiftsI)-1,ops.Nchan)+1).*(mod(shiftsI,1));
    figure;
    set(gcf, 'Color', 'w')
    % raster plot of all spikes at their original depths
    st_shift = mod(st3(:,2)+imin(st3(:,5),2) * dd - dmin ,dd*dmax)+dmin; %+ imin(batch_id)' * dd;dmin + dd * [1:dmax] - dd/2;
    for j = spkTh:100
        % for each amplitude bin, plot all the spikes of that size in the
        % same shade of gray
        ix = floor(st3(1:max(spkTh+10-j,1):end, 3)*2)==j; % the amplitudes are rounded to integers
        plot(st3(ix, 1)/ops.fs, st_shift(ix), '.', 'color', [1 1 1] * max(0, 1-j/40)) % the marker color here has been carefully tuned
        hold on
    end
    axis tight
    box off

    xlabel('time (sec)')
    ylabel('spike position (um)')
    title('Estimate for corrected drift map')
    print(gcf,[rez.ops.kilosort_folder 'SpikeHist_corrected.png'],'-dpng')
    close(gcf)

    figure;
    set(gcf, 'Color', 'w')
    % raster plot of all spikes at their original depths
    imagesc(sq(mean(3*Fnew+FX,2)))
    g=gca;
    g.YAxis.Direction='normal';
    xlabel('time (batch id)')
    ylabel('spike position (upsampled id)')
    title('Cleaned spike histogram')
    print(gcf,[rez.ops.kilosort_folder 'SpikeHist_cleaned.png'],'-dpng')
    close(gcf)
end
%%
% convert to um 
dshift = imin * dd;

% this is not really used any more, should get taken out eventually
[~, rez.iorig] = sort(mean(dshift, 2));

if do_correction
    % sigma for the Gaussian process smoothing
    %sig = rez.ops.sig;
    % register the data batch by batch
    dprev = gpuArray.zeros(ops.ntbuff,ops.Nchan, 'single');
    for ibatch = 1:Nbatches
        dprev = shift_batch_on_disk2(rez, ibatch, dshift(ibatch, 2), yq(2), dd*5/2, dprev);
    end
    fprintf('time %2.2f, Shifted up/down %d batches. \n', toc, Nbatches)
else
    fprintf('time %2.2f, Skipped shifting %d batches. \n', toc, Nbatches)
end

% keep track of dshift 
rez.dshift = dshift;
% keep track of original spikes
rez.st0 = st3;

rez.F = F;
rez.F0 = F0;

%rez.F0m = F0m;

% next, we can just run a normal spike sorter, like Kilosort1, and forget about the transformation that has happened in here 

%%



