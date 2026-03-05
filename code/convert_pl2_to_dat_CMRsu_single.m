function convert_pl2_to_dat_CMRsu_single(recordingStruct)
% Convert .pl2 file to .dat file (binary file)
%
% 9/24/2018, yoon (yoonbai@utexas.edu)
% 12/08/2022 oliver changed to run twice for dual recordings with
%                   potentially different drift correction in Kilosort3


%addpath(genpath('../Matlab Offline Files SDK/'));

Freq=recordingStruct.rec_srate;
[~,chanNames]=plx_adchan_names(recordingStruct.rec_FileName);
widebandUnits=find((chanNames(:,1)=='W') & (chanNames(:,2)=='B'));
assert(mod(length(widebandUnits),2)==0,'Found an odd number of wideband channels')
%channelNumber = internalPL2ResolveChannel(pl2.AnalogChannels, pl2Channel);
nChannels=length(widebandUnits);
disp(['Number of wideband channels: ', num2str(nChannels)])
pl2 = PL2GetFileIndex(recordingStruct.rec_FileName);

num_electrode_channels=ceil(nChannels/2);

%do reading/writing in batches (memory issue!)
nMs=40;
nSide=1;
nCycle=2*nSide+1;
warmUp=2*nCycle*nMs;
framesPerBatch=warmUp*6e3;
nBatches=ceil((recordingStruct.rec_nSamples-warmUp)/framesPerBatch);
CoeffToConvertToUnits=(pl2.AnalogChannels{1}.CoeffToConvertToUnits * 1000);

hKer=hanning(21)/10;%only concern about slow fluctuations here
hKer=hKer(2:end-1,1)';

%TODO: do common reference averaging first, then upsampling (should be a
%lot faster). Maybe even downsample for CAR (or some interleaved strategy)?
FF= fopen(recordingStruct.dat_file_path.(recordingStruct.visual_area_1),'w');
                  
if nBatches>1
    for q=1:nBatches
        new_mat = zeros(num_electrode_channels,(framesPerBatch+warmUp));
        for channel_id = 1:num_electrode_channels
            % [adfreq, nad, tsad, fnad, ad_matrix(channel_id+1,:)] = plx_ad(recordingStruct.rec_FileName, channel_id);
            if q==1
                ad=PL2AdSpan(recordingStruct.rec_FileName, widebandUnits(channel_id),1,framesPerBatch+warmUp);
                new_mat(channel_id,:) = ad.Values';
            elseif q<nBatches
                ad=PL2AdSpan(recordingStruct.rec_FileName, widebandUnits(channel_id),(q-1)*framesPerBatch-warmUp/2+1,q*framesPerBatch+warmUp/2);
                new_mat(channel_id,:) = ad.Values';
            else
                ad=PL2AdSpan(recordingStruct.rec_FileName, widebandUnits(channel_id),recordingStruct.rec_nSamples-framesPerBatch-warmUp+1,recordingStruct.rec_nSamples);
                new_mat(channel_id,:) = ad.Values';
            end
        end
        
        %hoping to reduce slow, global fluctuations first, standard CMR
        avgMat=conv(median(new_mat, 1),hKer,'full');
        avgMat(1,10:18)=avgMat(1,10:18)+avgMat(1,9:-1:1);
        avgMat(1,end-17:end-9)=avgMat(1,end-17:end-9)+avgMat(1,end:-1:end-8);
        new_mat = new_mat - avgMat(1,10:end-9);

        %want to do some kind of more short-term common average referencing
        avgMat=zeros(num_electrode_channels/8,num_electrode_channels/8-1);
        for i=1:num_electrode_channels/8
            avgMat(i,min(i,num_electrode_channels/8-1))=avgMat(i,min(i,num_electrode_channels/8-1))+0.5;
            avgMat(i,max(i-1,1))=avgMat(i,max(i-1,1))+0.5;
        end
        commonAverage=reshape(mean(median(reshape(new_mat,2,4,num_electrode_channels/8,[]),2),1),num_electrode_channels/8,[])+...
            avgMat*reshape(mean(median(reshape(new_mat(4*(framesPerBatch+warmUp)+1:end-4*(framesPerBatch+warmUp)),2,4,num_electrode_channels/8-1,[]),2),1),num_electrode_channels/8-1,[]);

        %(there is no way that I would find a signal spread across more than 3
        %electrodes)
        
        %sliding mean of common average (blocks of 8 electrodes)
        pwlCycle=floor(Freq/60);
        h=cumsum(cat(2,commonAverage(:,nMs:-1:1),commonAverage,commonAverage(:,end:-1:end-nMs+1)),2)/(2*nMs);
        commonAverage=commonAverage-(h(:,2*nMs+1:end)-h(:,1:end-2*nMs));
        CAsq=conv2(cat(2,commonAverage(:,1+pwlCycle:2*pwlCycle),commonAverage,commonAverage(:,end-2*pwlCycle+1:end-pwlCycle)).^2,...
            ones(1,2*pwlCycle+1)/(2*pwlCycle+1),'valid');
        CAstd=sqrt(CAsq)*(2*pwlCycle+1)/(2*pwlCycle);
        
        %want to do a projection on this common average signal
        CAnormed=commonAverage./CAstd;
        
        %windows of 1 ms
        nBlocks=floor((framesPerBatch+warmUp)/nMs/nCycle)*nCycle;
        %initialize a matrix
        
        if q==1
            CARsignal= zeros(num_electrode_channels,framesPerBatch+warmUp/2);
        elseif q<nBatches  
            CARsignal= zeros(num_electrode_channels,framesPerBatch);
        else
            CARsignal= zeros(num_electrode_channels,mod(recordingStruct.rec_nSamples-warmUp-1,framesPerBatch)+1+warmUp/2);
        end
        parfor channel_id = 1:num_electrode_channels
            i1=floor(channel_id*(num_electrode_channels/8-1)/(num_electrode_channels+1))+1;
            i2=mod(channel_id*(num_electrode_channels/8-1)/(num_electrode_channels+1),1);
            IX=zeros(1,num_electrode_channels/8);
            IX(1,i1)=(1-i2);
            IX(1,i1+1)=i2;
            %IX(1,i1+2)=i2;
            CAinterp=IX*CAnormed/std(IX*CAnormed);
            h0=new_mat(channel_id,:);
            h=cumsum(h0,2);
            %compute projection
            h=(h0(1,nMs+1:end-nMs)-(h(1,2*nMs+1:end)-h(1,1:end-2*nMs))/(2*nMs)).*CAinterp(1,nMs+1:end-nMs);
            %want to have a way to reduce the effect of spikes?
            htest=sort(reshape(h(1,1:(nBlocks-2)*nMs),nMs,nBlocks-2),1);
            hproj=mean(htest(6:end-5,:),1);%essentially cutting out a potentially leftover spike here
            hproj(2:end-1)=0.25*hproj(1:end-2)+0.5*hproj(2:end-1)+0.25*hproj(3:end);
            hproj=cat(2,hproj(1,2)*ones(1,3),hproj(1,2:end-1),hproj(1,end-1)*ones(1,1+nCycle));
            %want to average over one powerline cycle -- too long, unfortunately!
            %hproj=conv(cat(2,mean(hproj(1,1:nCycle))*ones(1,nSide+2),hproj,...
            %    mean(hproj(1,end-nCycle+1:end))*ones(1,nSide+nCycle)),[0.25 0.5 0.25],'valid');
            h=h0-CAinterp.*interp1(-nMs/2+1:nMs:(nBlocks+nCycle-1)*nMs+nMs/2,hproj,1:(framesPerBatch+warmUp));
            if q==1
                CARsignal(channel_id,:)=h(1,1:end-warmUp/2)/ ...
                    CoeffToConvertToUnits;
            elseif q<nBatches
                CARsignal(channel_id,:)=h(1,warmUp/2+1:end-warmUp/2)/ ...
                    CoeffToConvertToUnits;
            else
                CARsignal(channel_id,:)=h(1,end-mod(recordingStruct.rec_nSamples-warmUp-1,framesPerBatch)-warmUp/2:end)/ ...
                    CoeffToConvertToUnits;
            end
        end
        %write to file
        if q==1
            fprintf('Writing recordings to %s\n', recordingStruct.dat_file_path.(recordingStruct.visual_area_1));
            fwrite(FF, int16(round(reshape(CARsignal,[],1))), 'int16');
        elseif q<nBatches
            fwrite(FF, int16(round(reshape(CARsignal,[],1))), 'int16');
        else
            fwrite(FF, int16(round(reshape(CARsignal,[],1))), 'int16');
            fprintf('Written recordings to %s\n', recordingStruct.dat_file_path.(recordingStruct.visual_area_1));
        end
    end
else
    error('short recording?')
end
fclose(FF);  

% FF= fopen(recordingStruct.dat_file_path.(recordingStruct.visual_area_2),'w');
% if nBatches>1
%     for q=1:nBatches
%         new_mat = zeros(num_electrode_channels,(framesPerBatch+warmUp));
%         for channel_id = 1:num_electrode_channels
%             % [adfreq, nad, tsad, fnad, ad_matrix(channel_id+1,:)] = plx_ad(recordingStruct.rec_FileName, channel_id);
%             if q==1
%                 ad=PL2AdSpan(recordingStruct.rec_FileName, widebandUnits(channel_id+num_electrode_channels),1,framesPerBatch+warmUp);
%                 new_mat(channel_id,:) = ad.Values';
%             elseif q<nBatches
%                 ad=PL2AdSpan(recordingStruct.rec_FileName, widebandUnits(channel_id+num_electrode_channels),(q-1)*framesPerBatch-warmUp/2+1,q*framesPerBatch+warmUp/2);
%                 new_mat(channel_id,:) = ad.Values';
%             else
%                 ad=PL2AdSpan(recordingStruct.rec_FileName, widebandUnits(channel_id+num_electrode_channels),recordingStruct.rec_nSamples-framesPerBatch-warmUp+1,recordingStruct.rec_nSamples);
%                 new_mat(channel_id,:) = ad.Values';
%             end
%         end
%         
%         avgMat=conv(median(new_mat, 1),hKer,'full');
%         avgMat(1,10:18)=avgMat(1,10:18)+avgMat(1,9:-1:1);
%         avgMat(1,end-17:end-9)=avgMat(1,end-17:end-9)+avgMat(1,end:-1:end-8);
%         new_mat = new_mat - avgMat(1,10:end-9);
% 
%         %want to do some kind of common average referencing
%         avgMat=zeros(num_electrode_channels/8,num_electrode_channels/8-1);
%         for i=1:num_electrode_channels/8
%             avgMat(i,min(i,num_electrode_channels/8-1))=avgMat(i,min(i,num_electrode_channels/8-1))+0.5;
%             avgMat(i,max(i-1,1))=avgMat(i,max(i-1,1))+0.5;
%         end
%         commonAverage=reshape(mean(median(reshape(new_mat,2,4,num_electrode_channels/8,[]),2),1),num_electrode_channels/8,[])+...
%             avgMat*reshape(mean(median(reshape(new_mat(4*(framesPerBatch+warmUp)+1:end-4*(framesPerBatch+warmUp)),2,4,num_electrode_channels/8-1,[]),2),1),num_electrode_channels/8-1,[]);
% 
%         %(there is no way that I would find a signal spread across more than 3
%         %electrodes)
%         
%         %sliding mean of common average (blocks of 8 electrodes)
%         pwlCycle=floor(Freq/60);
%         h=cumsum(cat(2,commonAverage(:,nMs:-1:1),commonAverage,commonAverage(:,end:-1:end-nMs+1)),2)/(2*nMs);
%         commonAverage=commonAverage-(h(:,2*nMs+1:end)-h(:,1:end-2*nMs));
%         CAsq=conv2(cat(2,commonAverage(:,1+pwlCycle:2*pwlCycle),commonAverage,commonAverage(:,end-2*pwlCycle+1:end-pwlCycle)).^2,...
%             ones(1,2*pwlCycle+1)/(2*pwlCycle+1),'valid');
%         CAstd=sqrt(CAsq)*(2*pwlCycle+1)/(2*pwlCycle);
%         
%         %want to do a projection on this common average signal
%         CAnormed=commonAverage./CAstd;
%         
%         %windows of 1 ms
%         nBlocks=floor((framesPerBatch+warmUp)/nMs/nCycle)*nCycle;
%         %initialize a matrix
%         if q==1
%             CARsignal= zeros(num_electrode_channels,framesPerBatch+warmUp/2);
%         elseif q<nBatches  
%             CARsignal= zeros(num_electrode_channels,framesPerBatch);
%         else
%             CARsignal= zeros(num_electrode_channels,mod(recordingStruct.rec_nSamples-warmUp-1,framesPerBatch)+1+warmUp/2);
%         end
%         parfor channel_id = 1:num_electrode_channels
%             i1=floor(channel_id*(num_electrode_channels/8-1)/(num_electrode_channels+1))+1;
%             i2=mod(channel_id*(num_electrode_channels/8-1)/(num_electrode_channels+1),1);
%             IX=zeros(1,num_electrode_channels/8);
%             IX(1,i1)=(1-i2);
%             IX(1,i1+1)=i2;
%             %IX(1,i1+2)=i2;
%             CAinterp=IX*CAnormed/std(IX*CAnormed);
%             h0=new_mat(channel_id,:);
%             h=cumsum(h0,2);
%             %compute projection
%             h=(h0(1,nMs+1:end-nMs)-(h(1,2*nMs+1:end)-h(1,1:end-2*nMs))/(2*nMs)).*CAinterp(1,nMs+1:end-nMs);
%             %want to have a way to reduce the effect of spikes?
%             htest=sort(reshape(h(1,1:(nBlocks-2)*nMs),nMs,nBlocks-2),1);
%             hproj=mean(htest(6:end-5,:),1);%essentially cutting out a potentially leftover spike here
%             hproj(2:end-1)=0.25*hproj(1:end-2)+0.5*hproj(2:end-1)+0.25*hproj(3:end);
%             hproj=cat(2,hproj(1,2)*ones(1,3),hproj(1,2:end-1),hproj(1,end-1)*ones(1,1+nCycle));
%             %want to average over one powerline cycle -- too long, unfortunately!
%             %hproj=conv(cat(2,mean(hproj(1,1:nCycle))*ones(1,nSide+2),hproj,...
%             %    mean(hproj(1,end-nCycle+1:end))*ones(1,nSide+nCycle)),ones(1,nCycle)/nCycle,'valid');
%             %subtract projection
%             h=h0-CAinterp.*interp1(-nMs/2+1:nMs:(nBlocks+nCycle-1)*nMs+nMs/2,hproj,1:(framesPerBatch+warmUp));
%             if q==1
%                 CARsignal(channel_id,:)=h(1,1:end-warmUp/2)/ ...
%                     CoeffToConvertToUnits;
%             elseif q<nBatches
%                 CARsignal(channel_id,:)=h(1,warmUp/2+1:end-warmUp/2)/ ...
%                     CoeffToConvertToUnits;
%             else
%                 CARsignal(channel_id,:)=h(1,end-mod(recordingStruct.rec_nSamples-warmUp-1,framesPerBatch)-warmUp/2:end)/ ...
%                     CoeffToConvertToUnits;
%             end
%         end        
%         %write to file
%         if q==1
%             fprintf('Writing recordings to %s\n', recordingStruct.dat_file_path.(recordingStruct.visual_area_2));
%             fwrite(FF, int16(round(reshape(CARsignal,[],1))), 'int16');
%         elseif q<nBatches
%             fwrite(FF, int16(round(reshape(CARsignal,[],1))), 'int16');
%         else
%             fwrite(FF, int16(round(reshape(CARsignal,[],1))), 'int16');
%             fprintf('Written recordings to %s\n', recordingStruct.dat_file_path.(recordingStruct.visual_area_2));
%         end
%     end
% else
%     error('short recording?')
% end
% fclose(FF);
poolobj = gcp('nocreate');
delete(poolobj);
end
