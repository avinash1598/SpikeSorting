
%make a kernel for initial spike detection and alignment
ops.upN=11;
ops.nsK=8;
ops.upD=4;


x=cumsum([zeros(1,ops.upD-1) cos(linspace(-1,1,ops.upD*(ops.nsK-2)+1)*pi/2)-0.5*sin(linspace(-1,1,ops.upD*(ops.nsK-2)+1)*pi)]);
y=reshape(x(ops.upD+1:end)-x(1:end-ops.upD),ops.upD,ops.nsK-2);
y=y./sqrt(sum(y.^2,2))*1.2;%increase a little for parameter consistency(threshold -6 --> -5)
X=zeros(ops.upN,ops.nsK);
X(1:4,2:end-1)=y([2 3 1 4],:);
X(6:2:10,1:end-2)=y(1:3,:);
X(5:2:11,3:end)=y(end:-1:1,:);

ops.upSampleKer=X;
ops.upI1=[0 0.25 0.75 0.5 0.5 0.75 0.25];
ops.upDT=[0 0 1 0 1 0 1];
ops.spikeKernel=X(1,2:end-2)';