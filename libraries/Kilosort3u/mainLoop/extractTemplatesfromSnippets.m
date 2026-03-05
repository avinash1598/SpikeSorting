function [wTEMP, wPCA, wSWE] = extractTemplatesfromSnippets(rez, nPCs)
% this function is very similar to extractPCfromSnippets.
% outputs not just the PC waveforms, but also the template "prototype", 
% basically k-means clustering of 1D waveforms. 

ops = rez.ops;
cutP=(abs((1:ops.nt0)-ops.nt0min-0.5)>1);

% skip every this many batches
nskip = getOr(ops, 'nskip', 25);

Nbatch      = rez.temp.Nbatch;
NT  	= ops.NT;
batchstart = 0:NT:NT*Nbatch;

fid = fopen(ops.fproc, 'r'); % open the preprocessed data file

k = 0;
dd = gpuArray.zeros(ops.nt0, 5e4, 'single'); % preallocate matrix to hold 1D spike snippets
for ibatch = 1:nskip:Nbatch
    if ops.goodbatch(ibatch)
        offset = 2 * ops.Nchan*batchstart(ibatch);
        fseek(fid, offset, 'bof');
        dat = fread(fid, [ops.Nchan NT], '*int16');
        dat = dat';
    
        % move data to GPU and scale it back to unit variance
        dataRAW = gpuArray(dat);
        dataRAW = single(dataRAW);
        dataRAW = dataRAW / ops.scaleproc;
        
        %let's convolve this with a narrow 'spike' ---JOM ---
        dataRAWC=conv2(dataRAW,ops.spikeKernel,'same');
        %---
    
        % find isolated spikes from each batch
        [row, col, mu] = isolated_peaks_new(dataRAWC, ops);%use convoluted traces -- JOM
    
        % for each peak, get the voltage snippet from that channel
        clips = get_SpikeSample(dataRAW, row, col, ops, 0);
        
        %want to smoothly transition to zero, for all those circshift
        %operations. Also want to reduce slow voltage fluctuations --- JOM
        c = ops.templateWindow.*sq(clips(:, :)-0.5*mean(clips(cutP,:),1));
        % want to give a higher weight (i.e. amplitude) to narrower spikes, and
        % bias the PCAs and templates to look for narrow spikes --- JOM
        c=c.*sum(abs(c).^2.5,1).^(0.4)./sq(sum(c.^2+eps,1));
    
        if k+size(c,2)>size(dd,2)
            dd(:, 2*size(dd,2)) = 0;
        end
    
        dd(:, k + (1:size(c,2))) = c;
        k = k + size(c,2);
        if k>1e5
            break;
        end
    end
end
fclose(fid);

% discard empty samples
dd = dd(:, 1:k);

% initialize the template clustering with random waveforms
% wTEMP = dd(:, randperm(size(dd,2), nPCs));
wTEMP = dd(:, round(linspace(1, size(dd,2), 2*nPCs)));
wTEMP = wTEMP ./ sum(wTEMP.^2,1).^.5; % normalize them

% JOM --- reproducibility issue: at first iteration, use reasonably common waveforms ---
cc = wTEMP' * dd(:,5:5:end);
[amax, imax] = max(cc,[],1);
h=mean(amax);
amax=min(max(amax-h/2,0),10*h);
h=accumarray(imax',amax,[2*nPCs 1]);
[~,hI]=sort(h,'descend');
wTEMP = dd(:, round(linspace(1, size(dd,2), nPCs)));
for j = 1:nPCs
    h=find(imax==hI(j))*5;
    wTEMP(:,j)  = dd(:,h) * amax(imax==hI(j))'; % weighted average to get new cluster means
end
wTEMP = wTEMP ./ sum(wTEMP.^2,1).^.5; % unit normalize
%--- 

for i = 1:10
  % at each iteration, assign the waveform to its most correlated cluster
   cc = wTEMP' * dd;
   [amax, imax] = max(cc,[],1);
   h=mean(amax);
   amax=min(max(amax,0),10*h);% --- JOM robustness to noise
   for j = 1:nPCs
       wTEMP(:,j)  = dd(:,imax==j) * amax(imax==j)'; % weighted average to get new cluster means
   end
   wTEMP = wTEMP ./ sum(wTEMP.^2,1).^.5; % unit normalize
end

dd = double(gather(dd));
%I need pure temporal shifts in the principal components -- 1 frame? ---JOM
%also adding small baseline shifts -- 0.03? 
dd=cat(2,dd,circshift(dd,1,1),circshift(dd,-1,1),dd+0.03*ops.templateWindow,dd-0.03*ops.templateWindow);
%---
[U Sv V] = svdecon(dd); % the PCs are just the left singular vectors of the waveforms

wPCA = gpuArray(single(U(:, 1:nPCs))); % take as many as needed
%wPCA(:,1) = - wPCA(:,1) * sign(wPCA(ops.nt0min,1));  % adjust the arbitrary sign of the first PC so its negativity is downward
% JOM --- Set the sign of each PC corresponding such that its sign
%weighted energy becomes negative. I also want to return the sign weighted energy of each PC -- JOM
wSWE = sum(wPCA.^3,1);%use skewness
wPCA = - sign(wSWE).*wPCA;
wSWE = - abs(wSWE);