function formatFigure(labelX,labelY,titleName,bLogX,bLogY,fsLabels,fsTicks,axisHandle)

%formatFigure(labelX,labelY,titleName,bLogX,bLogY,fsLabels,fsTicks,axisHandle)
%
%   example call: formatFigure('X','Y','Title',0,0,20,20)
%
% automatically format figure with axis labels, title, log/linear scaling,
% and specified fontsize


if ~exist('titleName','var')
    titleName = [];
end
if ~exist('axisHandle','var') || isempty(axisHandle)
    axisHandle = gca;
end
if ~exist('bLogX','var') || isempty(bLogX)
    bLogX = 0;
end
if ~exist('bLogY','var') || isempty(bLogY)
    bLogY = 0;
end
if ~exist('fsLabels','var') || isempty(fsLabels)
    fsLabels = 26;
end

if ~exist('fsTicks','var')
    fsTicks = 22;
end

xlabel(labelX,'fontsize',fsLabels);
ylabel(labelY,'fontsize',fsLabels);
title(titleName,'fontsize',fsLabels);
% v       = axis;
% handle  = title(titleName,'fontsize',fsLabels);
% set(handle,'Position',[v(1)+0.5 v(4)+0.25 0]);

if bLogX == 1
    set(axisHandle,'xscale','log');
end
if bLogY == 1
    set(axisHandle,'yscale','log');
end

set(gca,'fontsize',fsTicks);
set(gca,'fontweight','bold');
set(gcf,'color','w');
set(gca,'tickdir','out');

set(gca,'box','off')
box off;