% Define MODIS Aqua download directory
modisFolder = '/Users/ep_pabtru/Library/CloudStorage/OneDrive-UniversityofSouthampton/Desktop_old/desktop 05052020/PhD/Databases/MODIS Aqua';

% List all .nc files
ncFiles = dir(fullfile(modisFolder, '*.nc'));

% Threshold size (1 MB in bytes)
minFileSize = 1 * 1024 * 1024;  % 1 MB

% Initialize counter
deletedFiles = 0;

% Loop through files and check their sizes
for i = 1:numel(ncFiles)
    filePath = fullfile(modisFolder, ncFiles(i).name);
    if ncFiles(i).bytes < minFileSize
        fprintf('Deleting corrupted file: %s (Size: %.2f KB)\n', ncFiles(i).name, ncFiles(i).bytes / 1024);
        delete(filePath);
        deletedFiles = deletedFiles + 1;
    end
end

fprintf('Total corrupted files removed: %d\n', deletedFiles);
