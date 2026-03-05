function [general_anal_folder, electrodMap_folder, configFile_folder, sorted_data_folder] = ga_add_libraries(BASEDIR)

% folders:
% general_anal_folder     = '/media/data/share/users/Zoe/general_analysis/';
general_anal_folder     = BASEDIR;
electrodMap_folder      = fullfile(general_anal_folder, 'electrodeMaps\');
configFile_folder       = fullfile(general_anal_folder, 'configFiles');
sorted_data_folder      = fullfile(general_anal_folder, 'sortedData');

% add libraries
library_path            = fullfile(general_anal_folder, 'libraries\');
addpath(genpath(library_path));

end