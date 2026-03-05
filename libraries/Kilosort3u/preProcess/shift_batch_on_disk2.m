function dprev = ...
    shift_batch_on_disk2(rez, ibatch, shifts, ysamp, dmin, dprev)
% register one batch of a whitened binary file

ops = rez.ops;
Nbatch      = rez.temp.Nbatch;
NT  	      = ops.NT;

batchstart = 0:NT:NT*Nbatch; % batches start at these timepoints
offset = 2 * ops.Nchan*batchstart(ibatch); % binary file offset in bytes
shiftsI=-shifts/dmin;
% upsample the shift for each channel using interpolation
if length(ysamp)>1
    shifts = interp1(ysamp, shifts, rez.yc, 'makima', 'extrap');
    shiftsI=reshape(-shifts/dmin,1,[]);
end
% load the batch
fclose all;
ntb = ops.ntbuff;
fid = fopen(ops.fproc, 'r+');
fseek(fid, offset, 'bof');
dat = single(fread(fid, [ops.Nchan NT+ntb], '*int16')');

% % 2D coordinates for interpolation 
% xp = cat(2, rez.xc, rez.yc);
% 
% % 2D kernel of the original channel positions 
% Kxx = kernel2D(xp, xp, sig);
% % 2D kernel of the new channel positions
% yp = xp;
% yp(:, 2) = yp(:, 2) - shifts; % * sig;
% Kyx = kernel2D(yp, xp, sig);
% 
% % kernel prediction matrix
% M = Kyx /(Kxx + .01 * eye(size(Kxx,1)));
% 
% % the multiplication has to be done on the GPU
% dati = gpuArray(single(dat)) * gpuArray(M)';

%still need to fix this for stereotrodes ---JOM
dati=dat(:,mod((1:ops.Nchan)+floor(shiftsI)-1,ops.Nchan)+1).*(1-mod(shiftsI,1))+dat(:,mod((1:ops.Nchan)+ceil(shiftsI)-1,ops.Nchan)+1).*(mod(shiftsI,1));

w_edge = linspace(0, 1, ntb)';
dati(1:ntb, :) = w_edge .* dati(1:ntb, :) + (1 - w_edge) .* dprev;

if size(dati,1)==NT+ntb
    dprev = dati(NT+[1:ntb], :);
else
    dprev = [];
end
dati = int16(dati(1:NT, :));

%dat_cpu = gather(int16(dati));


% we want to write the aligned data back to the same file
fseek(fid, offset, 'bof');
fwrite(fid, dati', 'int16'); % write this batch to binary file

fclose(fid);

