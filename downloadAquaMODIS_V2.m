function downloadAquaMODIS_V2(startDate, endDate, appkey, product)
    % downloadAquaMODIS Downloads Aqua MODIS Level 3 8-day composite data from NASA
    % using specified date range. Automatically determines relevant 8-day intervals
    % within the date range and downloads each corresponding file.
    %
    % Parameters:
    % startDate: string in the format 'yyyy-mm-dd' (e.g., '2022-05-01')
    % endDate: string in the format 'yyyy-mm-dd' (e.g., '2022-06-30')
    % appkey: string, Earthdata AppKey for authentication
    % product: string, either 'CHL' for chlorophyll-a or 'PIC' for particulate inorganic carbon
    % appkey = 'ce5fe4f0bbb6d9a54915ab0ccc7ae2d9d722fb8b';

    % IMPORTANT NOTE FOR USERS 
    % ========================
    % The files will be downloaded where you are positioned
    
    % The `appkey` parameter is required for authenticated access to NASA's Ocean Color
    % data files. The `appkey` used in this function (`ce5fe4f0bbb6d9a54915ab0ccc7ae2d9d722fb8b`)
    % is specific to me and will eventually expire or become invalid.
    % If I haave give you this code, and want to share it with someone
    % else, do so but please erase my appkey. I have entrusted this only
    % with you.
    %
    % To obtain your own `appkey`:
    % 1. Register for an Earthdata account at https://urs.earthdata.nasa.gov/.
    % 2. Log in, navigate to "Applications" in your Earthdata profile, and generate a new AppKey.
    % 3. Replace the `appkey` parameter in the function call with your own AppKey string.
    %
    % This will ensure that the function continues to work for you. Keep your AppKey secure,
    % and do not share it publicly, as it is tied to your Earthdata account.

    % Expected output in the Command Window
    % downloadAquaMODIS(startDate, endDate, appkey, product)
    % Attempting to download: https://oceandata.sci.gsfc.nasa.gov/getfile/AQUA_MODIS.20220501_20220508.L3m.8D.CHL.chlor_a.4km.nc?appkey=ce5fe4f0bbb6d9a54915ab0ccc7ae2d9d722fb8b
    %   % Total    % Received % Xferd  Average Speed   Time    Time     Time  Current
    %                                  Dload  Upload   Total   Spent    Left  Speed
    %
    %   0     0    0     0    0     0      0      0 --:--:-- --:--:-- --:--:--     0
    %   0 39.0M    0  115k    0     0   181k      0  0:03:40 --:--:--  0:03:40  181k
    %  32 39.0M   32 12.6M    0     0  7297k      0  0:00:05  0:00:01  0:00:04 7297k
    %  75 39.0M   75 29.5M    0     0  11.1M      0  0:00:03  0:00:02  0:00:01 11.1M
    % 100 39.0M  100 39.0M    0     0  12.1M      0  0:00:03  0:00:03 --:--:-- 12.1M
    % Check that you are getting a netCDF file of about 40 MB

    % If you have any comments, ammendments, problems or suggestion please write
    % me at pabtru@noc.ac.uk
    % Pablo Trucco 06/11/2024
    % ======================

    %appkey = 'eyJ0eXAiOiJKV1QiLCJvcmlnaW4iOiJFYXJ0aGRhdGEgTG9naW4iLCJzaWciOiJlZGxqd3RwdWJrZXlfb3BzIiwiYWxnIjoiUlMyNTYifQ.eyJ0eXBlIjoiVXNlciIsInVpZCI6InBhYnRydSIsImV4cCI6MTc0Mzg2MDcxNSwiaWF0IjoxNzM4Njc2NzE1LCJpc3MiOiJodHRwczovL3Vycy5lYXJ0aGRhdGEubmFzYS5nb3YiLCJpZGVudGl0eV9wcm92aWRlciI6ImVkbF9vcHMiLCJhY3IiOiJlZGwiLCJhc3N1cmFuY2VfbGV2ZWwiOjN9.7KCFhIpsma4DU_8U1iRW8Mdebm1Rq3pmej0A3pnt1vQNODdWMdWqyiuIyFDC7kN4wfzFfzPABjW8U690YtB3fn6a--gwDL5X3C3FUNunODRNoRLSbxWmRZTgQetiFMAkzP3qV4NEfbQf73Z4OnVYYfdk-C3vh8KDJVoodNMMXdknGxb52DoNWui_niVLb3co7spdoTNhm-la_BtaWujHm7_OojkkjEJEMMcDbBW00YjAujPEL4tAoFefecNc4qeFkQImTXw-Mois-uTZ-TIyFmy8GtVVCo4gkMgtVXJn-BzHc6Z37GUxTDmdfwEeYNVyiM1i4_lP52LnWWk4hAB99Q';
    %%
   % User-defined settings
    minFileSize = 1 * 1024 * 1024; % 1 MB minimum file size
    maxRetries = 3;  % Number of times to retry a failed download
    downloadFolder = '/Users/ep_pabtru/Library/CloudStorage/OneDrive-UniversityofSouthampton/Desktop_old/desktop 05052020/PhD/Databases/MODIS Aqua';

    % Convert startDate and endDate to datetime format
    startDate = datetime(startDate, 'InputFormat', 'yyyy-MM-dd');
    endDate = datetime(endDate, 'InputFormat', 'yyyy-MM-dd');

    % Initialize the starting 8-day composite interval as the beginning of the startDate year
    compositeStartDate = datetime(year(startDate), 1, 1);
    
    % Download loop
    while compositeStartDate <= endDate
        compositeEndDate = compositeStartDate + days(7);

        % Check if the current 8-day interval falls within the specified range
        if compositeEndDate >= startDate && compositeStartDate <= endDate
            % Construct filename based on product choice
            if strcmpi(product, 'CHL')
                productCode = 'CHL.chlor_a';
            elseif strcmpi(product, 'PIC')
                productCode = 'PIC.pic';
            else
                error('Unsupported product type. Use "CHL" or "PIC".');
            end

            % Construct filename and local path
            fileName = sprintf('AQUA_MODIS.%s_%s.L3m.8D.%s.4km.nc', ...
                               datestr(compositeStartDate, 'yyyymmdd'), ...
                               datestr(compositeEndDate, 'yyyymmdd'), productCode);
            filePath = fullfile(downloadFolder, fileName);
            fileURL = sprintf('https://oceandata.sci.gsfc.nasa.gov/getfile/%s?appkey=%s', fileName, appkey);
            
            % Check if file already exists and is valid
            if isfile(filePath) && dir(filePath).bytes >= minFileSize
                fprintf('Skipping already downloaded: %s (%.2f MB)\n', fileName, dir(filePath).bytes / (1024 * 1024));
            else
                % Attempt to download with retries
                for attempt = 1:maxRetries
                    fprintf('Downloading attempt %d: %s\n', attempt, fileName);
                    system(sprintf('curl -L -o "%s" "%s"', filePath, fileURL));

                    % Verify the file size after download
                    if isfile(filePath) && dir(filePath).bytes >= minFileSize
                        fprintf('Download successful: %s (%.2f MB)\n', fileName, dir(filePath).bytes / (1024 * 1024));
                        break; % Exit retry loop if successful
                    else
                        fprintf('Download failed or corrupt: %s (Retrying...)\n', fileName);
                        if isfile(filePath)
                            delete(filePath); % Remove corrupt file
                        end
                    end
                end

                % If still failed after max retries, log the issue
                if ~isfile(filePath) || dir(filePath).bytes < minFileSize
                    fprintf('Failed after %d attempts: %s (Skipping...)\n', maxRetries, fileName);
                end
            end
        end

        % Move to the next 8-day interval
        compositeStartDate = compositeStartDate + days(8);
    end

    fprintf('MODIS Aqua download process complete.\n');
end