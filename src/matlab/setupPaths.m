function setupPaths()
% Add project subfolders so scripts can resolve data/models by file name.

thisFile = mfilename('fullpath');
thisDir = fileparts(thisFile);
repoRoot = fileparts(fileparts(thisDir));

addpath(thisDir);
addpath(fullfile(repoRoot, 'data', 'load-profiles'));
addpath(fullfile(repoRoot, 'models', 'simulink'));

disp('Project paths added successfully.');
end
