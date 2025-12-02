% Define input file with URLs and output folder
%urlFile = '/Users/ep_pabtru/Documents/github/MODIS_Aqua/url_MODIS_AQUA.txt'; 
urlFile='/Users/ep_pabtru/Library/CloudStorage/OneDrive-UniversityofSouthampton/Desktop_old/desktop 05052020/PhD/Databases/url_MODIS_AQUA.txt';
outputFolder = '/Users/ep_pabtru/Library/CloudStorage/OneDrive-UniversityofSouthampton/Desktop_old/desktop 05052020/PhD/Databases/MODIS_Aqua';

% Ensure output folder exists
if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

% Read URLs from file
fid = fopen(urlFile, 'r');
urls = textscan(fid, '%s', 'Delimiter', '\n');
fclose(fid);
urls = urls{1};

% Define authentication (use your own AppKey)
appKey = 'eyJ0eXAiOiJKV1QiLCJvcmlnaW4iOiJFYXJ0aGRhdGEgTG9naW4iLCJzaWciOiJlZGxqd3RwdWJrZXlfb3BzIiwiYWxnIjoiUlMyNTYifQ.eyJ0eXBlIjoiVXNlciIsInVpZCI6InBhYnRydSIsImV4cCI6MTc0Mzg2MDcxNSwiaWF0IjoxNzM4Njc2NzE1LCJpc3MiOiJodHRwczovL3Vycy5lYXJ0aGRhdGEubmFzYS5nb3YiLCJpZGVudGl0eV9wcm92aWRlciI6ImVkbF9vcHMiLCJhY3IiOiJlZGwiLCJhc3N1cmFuY2VfbGV2ZWwiOjN9.7KCFhIpsma4DU_8U1iRW8Mdebm1Rq3pmej0A3pnt1vQNODdWMdWqyiuIyFDC7kN4wfzFfzPABjW8U690YtB3fn6a--gwDL5X3C3FUNunODRNoRLSbxWmRZTgQetiFMAkzP3qV4NEfbQf73Z4OnVYYfdk-C3vh8KDJVoodNMMXdknGxb52DoNWui_niVLb3co7spdoTNhm-la_BtaWujHm7_OojkkjEJEMMcDbBW00YjAujPEL4tAoFefecNc4qeFkQImTXw-Mois-uTZ-TIyFmy8GtVVCo4gkMgtVXJn-BzHc6Z37GUxTDmdfwEeYNVyiM1i4_lP52LnWWk4hAB99Q';  % Replace with your actual NASA Earthdata AppKey

% Retry parameters
maxRetries = 3;  % Maximum retry attempts
minFileSize = 1 * 1024 * 1024;  % Minimum file size to consider valid (1 MB)

% Loop through each URL
for i = 1:length(urls)
    url = urls{i};
    [~, filename, ext] = fileparts(url);
    savePath = fullfile(outputFolder, [filename, ext]);

    % Append appkey to URL
    downloadURL = sprintf('%s?appkey=%s', url, appKey);

    % Check if file already exists and is valid
    if isfile(savePath) && dir(savePath).bytes >= minFileSize
        fprintf('Skipping already downloaded: %s (%.2f MB)\n', filename, dir(savePath).bytes / (1024 * 1024));
        continue;
    end

    % Download with retry mechanism
    for attempt = 1:maxRetries
        fprintf('Downloading attempt %d: %s\n', attempt, filename);
        cmd = sprintf('curl -L -o "%s" "%s"', savePath, downloadURL);
        system(cmd);

        % Verify the file size after download
        if isfile(savePath) && dir(savePath).bytes >= minFileSize
            fprintf('Download successful: %s (%.2f MB)\n', filename, dir(savePath).bytes / (1024 * 1024));
            break;
        else
            fprintf('Download failed or corrupt: %s (Retrying...)\n', filename);
            if isfile(savePath)
                delete(savePath); % Remove corrupt file
            end
        end
    end

    % If still failed after max retries, log the issue
    if ~isfile(savePath) || dir(savePath).bytes < minFileSize
        fprintf('Failed after %d attempts: %s (Skipping...)\n', maxRetries, filename);
    end
end

fprintf('MODIS Aqua download process complete.\n');
