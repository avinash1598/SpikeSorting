function rez  = template_learning(rez, tF, st3)

wPCA  = rez.wPCA;
%wSWE = rez.wSWE;% sign weighted energy should not depend on temporal sequence.
iC = rez.iC;
ops = rez.ops;

% old code
% %upsampled PCs --JOM
% uPCA=ops.TUmat*wPCA;
% %normalize
% uPCA=uPCA./sqrt(sum(uPCA.^2,1));
% %want to quantify temporal shifts
% % energy of relevant part (mean of signed energy)
% uPCE=sum((uPCA(ops.nt0min:3*ops.nt0min-4,:).^2.*ops.tAlignKer),1);
% tPCE=(-ops.nt0min+2:ops.nt0min-2)*(uPCA(ops.nt0min:3*ops.nt0min-4,:).*...
%     abs(uPCA(ops.nt0min:3*ops.nt0min-4,:)).*ops.tAlignKer);
% dtPCA=-(tPCE./uPCE/2)';%how much of a temporal shift (of the window) is needed (frames)
% %dtPCA=gpuArray(dtPCA);
% %---
% %make a lookup table for interpolated PCs (take upsampled PCs and then use for regular PCs)
% wrollU = zeros(size(wPCA,2),size(wPCA,2),21);
% %uPCA=gpuArray(uPCA);
% tlag = linspace(-4,4,25);
% for j = 1:length(tlag)
%     h=mod(tlag(j),1);
%     h0=floor(tlag(j));
%     %want to multiply from right side
%     wrollU(:,:,j) = (((1-h)*circshift(uPCA, h0, 1)+h*circshift(uPCA, h0+1, 1))' * uPCA)';
% end

%upsampled PCs --JOM
uPCA=ops.TUmat*wPCA;
%normalize
uPCA=uPCA./sqrt(sum(uPCA.^2,1));
%want to quantify temporal shifts
% energy of relevant part (mean of signed energy)
uPCE=ops.tAlignKer*wPCA;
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

xcup = rez.xcup;
ycup = rez.ycup;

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

% wrollB = zeros(size(wPCA,2),size(wPCA,2),5);
% dB = 0.2*[-1, 0, 1];
% for j = 1:length(dB)
%     h=wPCA+dB(j)*ops.templateWindow./sqrt(sum((wPCA+dB(j)*ops.templateWindow).^2,1));
%     wrollB(:,:,j) = h' * wPCA;
% end

%% split templates into batches
rmin = 0.6;
nlow = 100;
n0 = 0;
use_CCG = 0;

Nchan = rez.ops.Nchan;
Nk = size(iC,2);
yunq = unique(rez.yc);

ktid = int32(st3(:,2)) + 1;
tmp_chan = iC(1, :);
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
%hid = zeros(nst,1 , 'int32');

% ycup = rez.yc;
SmthCh=convmtx([0.5 1 1 0.5],11);
SmthCh=SmthCh(:,3:12);

hKer=hann(rez.ops.nt0)*5/(rez.ops.nt0-1);
hKer(rez.ops.nt0min-10:rez.ops.nt0min+10)=hKer(rez.ops.nt0min-10:rez.ops.nt0min+10)-hann(21)/10;
tic

for j = 1:numel(ycenter)
    if rem(j,5)==1
        fprintf('time %2.2f, GROUP %d/%d, units %d \n', toc, j, numel(ycenter), n0)    
    end
    
    y0 = ycenter(j);
    x0 = xcenter(j);    
    xchan = (abs(ycup - y0) < dmin) & (abs(xcup - x0) < dminx);
    itemp = find(xchan);
        
    if isempty(itemp)
        continue;
    end
    tin = ismember(ktid, itemp);
    pid = ktid(tin);
    data = tF(tin, :, :);
    
    if isempty(data)
        continue;
    end
%     size(data)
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
    %remove spikes I cannot align (we are only finding templates here...) -- JOM
    pid=pid(abs(dt-13)<12,:,:);
    data=data(abs(dt-13)<12,:,:);
    %---
    
    ich = unique(iC(:, itemp));
%     ch_min = ich(1)-1;
%     ch_max = ich(end);
    
    if numel(ich)<1
        continue;%??? --how would this happen?... ---JOM
    end
    
    nsp = size(data,1);
    dd = zeros(nsp, 6, numel(ich), 'single');
    for k = 1:length(itemp)
        ix = pid==itemp(k);
        % how to go from channels to different order
        [~,ia,ib] = intersect(iC(:,itemp(k)), ich);
        dd(ix, :, ib) = data(ix,:,ia);
    end

    kid = run_pursuit(dd, nlow, rmin, n0, wroll, ss(tin), use_CCG);
    
    [~, ~, kid] = unique(kid);
    nmax = max(kid);
    t0=0;
    for t = 1:nmax
        hq=dd(kid==t,:,:);
        [~,hqSorted]=sort(max(sq(hq(:,1,:))*SmthCh(1:size(hq,3),:),[],2));
        hqN=size(hq,1);
        h=median(hq(hqSorted(floor(2*hqN/3)+1:floor(hqN*0.95)+1),:,:),1);
        %spatial alignment
        hr=sum(h(:,:,2:end).*(hq(:,:,1:end-1)+hq(:,:,2:end))/2,[2,3]);
        hl=sum(h(:,:,1:end-1).*(hq(:,:,1:end-1)+hq(:,:,2:end))/2,[2,3]);
        hrr=sum(h(:,:,2:end).*hq(:,:,1:end-1),[2,3]);
        hll=sum(h(:,:,1:end-1).*hq(:,:,2:end),[2,3]);
        [~,hs]=max(cat(2,sum(hq.^2,[2 3]),hr,hl,hrr,hll),[],2);
        hm=gpuArray(zeros(size(hq)));
        hm(hs<4,:,:)=hq(hs<4,:,:);
        hm(hs==2,:,2:end)=0.5*hm(hs==2,:,2:end)+0.5*hq(hs==2,:,1:end-1);
        hm(hs==3,:,1:end-1)=0.5*hm(hs==3,:,1:end-1)+0.5*hq(hs==3,:,2:end);
        hm(hs==4,:,2:end)=hq(hs==4,:,1:end-1);
        hm(hs==5,:,1:end-1)=hq(hs==5,:,2:end);
        %aligned template (only take a quarter of likely nice spikes)
        h=gather(sq(median(hm(hqSorted(floor(hqN*0.7)+1:floor(hqN*0.95)+1),:,:),1)));
        %reduce spatial extent -- try without for now...
        %hm=sort(sum(h.^2,1));
        %h=h.*(1-(hm(4)+hm(5))./sum(h.^2+eps,1)/4);
        % want to avoid finding clusters with a wrong sign -- test for sign weighted energy ---JOM
        %need to align the 3 most significant, consecutive channels (due to
        %spatial upsampling)
        %[~,h0]=max(sum(h(:,1:end-2).^2+h(:,2:end-1).^2+h(:,3:end).^2,1),[],2);
        if sum((wPCA*h).^3,'all')<0 && sum(hKer'*(wPCA*h),'all')>0 && size(hq,1)>ops.Nbatch/5
            t0=t0+5;
            %--- JOM --- align spikes -- already aligned
            %create augmented data by shifting
            for tj=1:3
                hj=wrollU(:,:,tj*2+9)'*h;
                Wpca(:, ich, t0 -5 + tj + n0) = hj;
                if tj==2
                    for sj=[1 3]
                        Wpca(:, ich, t0 -1 + 1*(sj>2) + n0) = (1-abs(sj-2)/2)*hj+(max(sj-2,0)/2)*[zeros(6,1) hj(:,1:end-1)]+(max(2-sj,0)/2)*[hj(:,2:end) zeros(6,1)];
                    end
                end
            end
            %---
        end
    end
    %hid(tin) = gather(kid + n0);
    n0 = n0 + t0;
end
Wpca = Wpca(:,:,1:n0);
toc
%%
rez.W = zeros(61,0, 3, 'single');
rez.U = zeros(ops.Nchan,0,3, 'single');
rez.mu = zeros(1,0, 'single');
wAll= zeros(61,0, 'single');
%rez.wE= zeros(3,0, 'single'); %sign weighted energy, probably don't need
for  t = 1:n0
    dWU = wPCA * gpuArray(Wpca(:,:,t));
    [w,s,u] = svdecon(dWU);
    %need to do a better normalization --- JOM
    wsign=sum(w(11:25,1:3).^3.*hann(15),1);%use skewness
    %rez.wE(:,t,:) = gather(-abs(wsign));
    wsign=sign(wsign);
    %wsign = -sign(w(21,1));
    rez.W(:,t,:) = gather(-wsign.*w(:,1:3));
    wAll(:,t) = gather(sum(-wsign.*w(:,1:3)* s(1:3,1:3),2));
    rez.U(:,t,:) = gather(-wsign.*u(:,1:3) * s(1:3,1:3));
    %--- may want to penalize low sign weighted energy?
    %--- would need to make rez.U larger, in that case?
    rez.mu(t) = gather(sum(sum(rez.U(:,t,:).^2))^.5);
    %rez.mu(t) = gather(sum(sum(max(rez.U(:,t,:).^2-0.1,0)))^.5);
    rez.U(:,t,:) = rez.U(:,t,:) / rez.mu(t);
end

%%
rez.ops.wPCA = wPCA;
%plot templates
figure('Position',[0 0 1600 600]);
set(gcf, 'Color', 'w')
subplot(2,4,1)
imagesc(wAll)
title('Temporal Components Summed')
xlabel('Unit number');
ylabel('Time (samples)');
g=gca;
g.YAxis.Direction='normal';
colorbar()

subplot(2,4,5)
imagesc(sq(sum(rez.U,3)))
title('Spatial Components Summed')
xlabel('Unit number');
ylabel('Channel number');
g=gca;
g.YAxis.Direction='normal';
colorbar()

for j=1:3
    subplot(2,4,j+1)
    imagesc(rez.W(:,:,j))
    title(['Temporal Components ' num2str(j) '. PC'])
    xlabel('Unit number');
    ylabel('Time (samples)');
    g=gca;
    g.YAxis.Direction='normal';
    colorbar()

    subplot(2,4,j+5)
    imagesc(rez.U(:,:,j))
    title(['Spatial Components ' num2str(j) '. PC'])
    xlabel('Unit number');
    ylabel('Channel number');
    g=gca;
    g.YAxis.Direction='normal';
    colorbar()
end
drawnow
print(gcf,[rez.ops.kilosort_folder 'template_components.png'],'-dpng')
close(gcf)
