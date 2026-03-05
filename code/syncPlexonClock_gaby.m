function [interpolationTimesPDS, interpolationTimesPlx, maxreconstructionerrorInterp, firstTrialStart, PL2PTBfit, PL2PTB, PTB2PL, maxreconstructionerror] = syncPlexonClock_gaby(PDSlist, plx)
%convert PLDAPS to plexon: interp1(interpolationTimesPDS,interpolationTimesPlx,x)
%convert plexon to PLDAPS: interp1(interpolationTimesPlx,interpolationTimesPDS,x)

%load events only
%plx=ephys.readPlx(filenameE, false);
switchbits=false;
invertedBits=false;
%

b=plx.eventChannels.values;
b=double(typecast(int16(b),'uint16'));

if invertedBits
    b=bitcmp(b,'uint16');
end

if ~switchbits
    flagBits = log(bitshift(b,-8))/log(2) + 1;
    flagData = mod(b,2^8);
else
    flagBits = log(mod(b,2^8));
    flagData = bitshift(b,-8);
end
flagPlexonTime = double(plx.eventChannels.events);

% arrays to store valid time points
flagPlexonTrialStartTimeAll=[];
flagComputerTrialStartTimeAll=[];
firstTrialStartAll=zeros(1,length(PDSlist));
for ii=1:length(PDSlist)
    load(PDSlist{ii},'-mat');
    tstartinds=find(flagBits==PDS.initialParametersMerged.event.TRIALSTART);
    %tenopinds=find(flagBits==PDS.initialParametersMerged.event.TRIALEND);
    
    flagData2=flagData(isinf(flagBits));
    %                 sixlets((isinf(flagBits)),:)=[flagData2(1:end-5),flagData2(2:end-4),flagData2(3:end-3),flagData2(4:end-2),flagData2(5:end-1),flagData2(6:end); ones(5,6)];
    %                 tmpdn=cellfun(@(X) X.unique_number, PDS.data,'uniformOutput',false);
    %                 [has, hind]=ismember(datenum(mod(vertcat(tmpdn{:}),2^8)),datenum(sixlets));
    fivelets=zeros(length(flagBits),5);
    fivelets((isinf(flagBits)),:)=[flagData2(1:end-4),flagData2(2:end-3),flagData2(3:end-2),flagData2(4:end-1),flagData2(5:end); ones(4,5)];
    tmpdn=cellfun(@(X) X.unique_number, PDS.data,'uniformOutput',false);
    sixletsPlexon=[ones(size(fivelets,1),1)*mod(tmpdn{1}(1),2^8) fivelets];
    sixletsPLDAPS=datenum(mod(vertcat(tmpdn{:}),2^8));
    [has, sixletPlexonInd]=ismember(sixletsPLDAPS,datenum(sixletsPlexon));
    matchedPLDAPSTrialNumbers=find(has);
    
    flagDatapixxTrialStartTime=nan(max(matchedPLDAPSTrialNumbers),1);
    flagComputerTrialStartTime=nan(max(matchedPLDAPSTrialNumbers),1);
    flagPlexonTrialStartTime=nan(max(matchedPLDAPSTrialNumbers),1);
    for imatchedTrial=matchedPLDAPSTrialNumbers'
        flagDatapixxTrialStartTime(imatchedTrial)=PDS.data{imatchedTrial}.timing.datapixxTRIALSTART(2);
        flagComputerTrialStartTime(imatchedTrial)=PDS.data{imatchedTrial}.timing.datapixxTRIALSTART(1);
    
        cadidatePlexonTrialStartInd=tstartinds(find(tstartinds>=min(sixletPlexonInd(imatchedTrial)),1,'first'));
        %check if trialNumbers match
        if mod(imatchedTrial(1),2^8)==flagData(cadidatePlexonTrialStartInd)
            flagPlexonTrialStartTime(imatchedTrial)=flagPlexonTime(cadidatePlexonTrialStartInd);
        else
            %display(imatchedTrial);
        end
    
    end
    
    validField=~isnan(flagPlexonTrialStartTime+flagDatapixxTrialStartTime+flagComputerTrialStartTime);
    flagComputerTrialStartTimeAll(end+1:end+length(validField),1)=flagComputerTrialStartTime(validField);
    flagPlexonTrialStartTimeAll(end+1:end+length(validField),1)=flagPlexonTrialStartTime(validField);
    firstTrialStartAll(ii)=PDS.data{1}.timing.datapixxTRIALSTART(1);
end

PL2PTBfit=[flagPlexonTrialStartTimeAll flagPlexonTrialStartTimeAll*0+1]\flagComputerTrialStartTimeAll;
PL2PTB=@(x) x*PL2PTBfit(1) + PL2PTBfit(2);
PTB2PL=@(x) (x - PL2PTBfit(2))/PL2PTBfit(1);

reconstructionerror=flagPlexonTrialStartTimeAll-PTB2PL(flagComputerTrialStartTimeAll);
%                 plot(reconstructionerror)
maxreconstructionerror=max(abs(reconstructionerror))*1000; %ms
disp(['max. reconstruction error: ' num2str(maxreconstructionerror) ' ms'])

%only do refinement if there are at least 200 timestamps (otherwise not useful to do)
if length(reconstructionerror)>200
    %do a local median reconstruction error
    locMedian=zeros(size(reconstructionerror));
    %to see whether there are potential outliers
    locStd=zeros(size(reconstructionerror));
    for i=1:floor(length(reconstructionerror)/10)-9
        locMedian((i+4)*10+1:(i+5)*10,1)=median(reconstructionerror((i-1)*10+1:(i+9)*10,1));
        locStd((i+4)*10+1:(i+5)*10,1)=std(reconstructionerror((i-1)*10+1:(i+9)*10,1));
    end
    locMedian(1:50,1)=locMedian(51,1);
    locMedian((i+5)*10+1:end,1)=locMedian((i+5)*10,1);
    locStd(1:50,1)=locStd(51,1);
    locStd((i+5)*10+1:end,1)=locStd((i+5)*10,1);
    
    goodTimeStamps=(reconstructionerror-locMedian)./(locStd+1e-5)<3; %these always exist.
    flagPlexonTrialStartTimeG=flagPlexonTrialStartTimeAll(goodTimeStamps);
    flagComputerTrialStartTimeG=flagComputerTrialStartTimeAll(goodTimeStamps);
    %
    minTimePlx=floor(min(flagPlexonTrialStartTimeG-100)/100)*100;
    maxTimePlx=ceil(max(flagPlexonTrialStartTimeG+100)/100)*100;
    interpolationTimesPlx=(minTimePlx:100:maxTimePlx)';
    interpolationTimesPDS=zeros(size(interpolationTimesPlx));
    for i=1:length(interpolationTimesPlx)
        %take 100 points and extrapolate
        [~,h]=mink(abs(flagPlexonTrialStartTimeG-interpolationTimesPlx(i)),100);
        hFit=[flagPlexonTrialStartTimeG(h) ones(100,1)]\flagComputerTrialStartTimeG(h);
        interpolationTimesPDS(i)=interpolationTimesPlx(i)*hFit(1) + hFit(2);
    end
    reconstructionerrorI=(flagPlexonTrialStartTimeAll-interp1(interpolationTimesPDS,interpolationTimesPlx,flagComputerTrialStartTimeAll))*1000;
    maxreconstructionerrorInterp=max(reconstructionerrorI);
    disp(['max. interpolation reconstruction error: ' num2str(max(reconstructionerrorI)) ' ms'])
    disp(['median interpolation reconstruction error: ' num2str(median(reconstructionerrorI)) ' ms'])
    firstTrialStart=interp1(interpolationTimesPDS,interpolationTimesPlx,firstTrialStartAll);
else
    maxreconstructionerrorInterp=[];
    interpolationTimesPDS=[];
    interpolationTimesPlx=[];
    firstTrialStart=PTB2PL(firstTrialStartAll);
end

%                 %
%                 PL2DPfit=[flagPlexonTrialStartTime(validField) flagPlexonTrialStartTime(validField)*0+1]\flagDatapixxTrialStartTime(validField);
%                 PL2DP=@(x) x*PL2DPfit(1) + PL2DPfit(2);
%                 DP2PL=@(x) (x - PL2DPfit(2))/PL2DPfit(1);
%                 
%                 reconstructionerrorDP=flagPlexonTrialStartTime(validField)-DP2PL(flagDatapixxTrialStartTime(validField));
%                 plot(reconstructionerrorDP)
%                 max(abs(reconstructionerrorDP))*1000 %ms