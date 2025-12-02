%% User-Defined Region of Interest (Modify as Needed)
regionName = 'South Georgia';  % Change this for other regions
latitudeLimits = [-58 -50];     % Modify as needed
longitudeLimits = [-42 -26];    % Modify as needed

%% Load Global GEBCO Data (For Visualization Only)
gebcoFile = '/Users/ep_pabtru/Library/CloudStorage/OneDrive-UniversityofSouthampton/Desktop_old/OTE/TRICUSO/GEBCO South Georgia/GEBCO_South_Georgia.nc';

latBathymetry = ncread(gebcoFile, 'lat');
lonBathymetry = ncread(gebcoFile, 'lon');
elevation = ncread(gebcoFile, 'elevation');

%% Load MODIS Aqua Data Files
modisFolder = '/Users/ep_pabtru/Library/CloudStorage/OneDrive-UniversityofSouthampton/Desktop_old/desktop 05052020/PhD/Databases/MODIS_Aqua';
ncFiles = dir(fullfile(modisFolder, '*.nc'));


% Initialize Time Series Storage as a Table
chlorophyllTimeSeries = table([], [], 'VariableNames', {'Date', 'Chlorophyll_Avg'});
corruptFiles = table(datetime([], 'ConvertFrom', 'datenum'), 'VariableNames', {'CorruptDate'});


% Initialize storage for cropped data
chlorophyll3D = [];  % 3D matrix for chlorophyll concentration
latGrid = [];        % Vector for latitudes used in cropping
lonGrid = [];        % Vector for longitudes used in cropping
timeVector = [];     % Vector for corresponding times


% Loop Through MODIS Aqua Files
for i = 1:numel(ncFiles)
    % Extract date from filename (assumes standard MODIS naming)
    dateStartStr = ncFiles(i).name(12:19);
    Date = datetime(dateStartStr, 'InputFormat', 'yyyyMMdd');

    % Full path to the NetCDF file
    ncFile = fullfile(modisFolder, ncFiles(i).name);

    try
        % Load Chlorophyll Data
        latMODIS = double(ncread(ncFile, 'lat'));
        lonMODIS = double(ncread(ncFile, 'lon'));
        chlorophyllA = double(squeeze(ncread(ncFile, 'chlor_a')));

        % Crop MODIS Aqua Data to User-Defined Region
        latIdx = find(latMODIS >= latitudeLimits(1) & latMODIS <= latitudeLimits(2));
        lonIdx = find(lonMODIS >= longitudeLimits(1) & lonMODIS <= longitudeLimits(2));

        if isempty(latIdx) || isempty(lonIdx)
            error('No valid data in the specified region.');
        end
            
        latSubset = latMODIS(latIdx);
        lonSubset = lonMODIS(lonIdx);
        chlorophyllSubset = chlorophyllA(lonIdx, latIdx);

        % Store chlorophyll time series (averaged over the region)
        Chlorophyll_Avg = mean(chlorophyllSubset(:), 'omitnan');
        chlorophyllTimeSeries = [chlorophyllTimeSeries; table(Date, Chlorophyll_Avg)];

    catch ME
        % Handle errors and log them
        fprintf('⚠️ Skipping corrupt file: %s (%s)\n', ncFiles(i).name, ME.message);
        
        % Store NaN for missing data
        chlorophyllTimeSeries = [chlorophyllTimeSeries; table(Date, NaN, 'VariableNames', {'Date','Chlorophyll_Avg'})];
        
        % Store the corrupt file date for debugging
        corruptFiles = [corruptFiles; table(Date, 'VariableNames', {'CorruptDate'})];
        
        continue; % Skip to the next file
    end


    % Ensure latGrid and lonGrid are set once (for first valid file)
    if isempty(latGrid) || isempty(lonGrid)
        latGrid = latSubset;  % Save latitudes
        lonGrid = lonSubset;  % Save longitudes
    end

    % Ensure cropped data matches the reference grid
    if size(chlorophyllSubset, 1) == length(lonGrid) && size(chlorophyllSubset, 2) == length(latGrid)
        % Store cropped chlorophyll data in a 3D matrix
        chlorophyll3D(:, :, end+1) = chlorophyllSubset;

        % Append corresponding time
        timeVector = [timeVector; Date];
    end


    %% Plot MODIS Chlorophyll with Bathymetry
    % figure;
    % m_proj('mercator', 'lon', longitudeLimits, 'lat', latitudeLimits);
    % 
    % % Plot Chlorophyll-a data with log scale
    % [X, Y] = meshgrid(lonSubset, latSubset);
    % h = m_pcolor(X, Y, log10(chlorophyllSubset'));
    % shading flat;
    % colormap(cmocean('algae', 30));  % Adjust colormap for chlorophyll
    % colorBar = colorbar('eastoutside');
    % colorBar.Label.String = 'Chlorophyll a (mg m^-^3)';
    % caxis([log10(0.1) log10(30)]);
    % colorBar.Ticks = log10([0.1, 0.3, 1, 3, 10, 30]);
    % colorBar.TickLabels = round(10.^colorBar.Ticks, 1);
    % colorBar.FontSize = 16;
    % 
    % hold on;
    % 
    % % Overlay Bathymetry Contours
    % [XBathymetry, YBathymetry] = meshgrid(lonBathymetry, latBathymetry);
    % contourLevels = [-4000:1000:-1000, -500, -200];
    % m_contour(XBathymetry, YBathymetry, elevation', contourLevels, 'LineColor', 'k', 'LineWidth', 0.75);
    % 
    % % Overlay Land
    % m_gshhs_i('patch', [0.7 0.7 0.7]); 
    % 
    % % Labels and Formatting
    % m_grid('box', 'fancy', 'tickdir', 'in', 'grid', 'on', ...
    %    'gridcolor', 'black', 'linestyle', ':', 'linewidth', 1.5, 'fontsize', 16);
    % 
    % title(['MODIS Aqua Chlorophyll - ', datestr(Date, 'dd-mmm-yyyy')], 'FontSize', 16);
    % hold off;
end

%% Display Time Series Data
figure;
pl=plot(chlorophyllTimeSeries.Date, movmean(chlorophyllTimeSeries.Chlorophyll_Avg, 4, 'omitnan'), 'k', 'LineWidth', 2);
hold on;

uniqueYears = unique(year(chlorophyllTimeSeries.Date));

yearTicks = datetime(uniqueYears, 1, 1);

ax = gca;
ax.FontSize = 20;
ax.XTick = yearTicks; % Set tick positions at the start of each year
ax.XTickLabel = datestr(yearTicks, 'yyyy'); % Display only the year
ax.YLabel.String = 'Chlorophyll-a (mg m^{-3})';
title('MODIS Aqua - South Georgia');
ax.XLim = [min(chlorophyllTimeSeries.Date), max(chlorophyllTimeSeries.Date)];
grid on;
hold off;



%% Climatology

% Extract Day of Year (DOY) for each observation
chlorophyllTimeSeries.DOY = day(chlorophyllTimeSeries.Date, 'dayofyear');

% Sort data by DOY
chlorophyllTimeSeries = sortrows(chlorophyllTimeSeries, 'DOY');

% Create scatter plot with gray color
figure;
scatter(chlorophyllTimeSeries.DOY, chlorophyllTimeSeries.Chlorophyll_Avg, 15, rgb('gray'), 'filled');
hold on;

% Compute climatological mean for each DOY
uniqueDOY = unique(chlorophyllTimeSeries.DOY);
meanChl = NaN(size(uniqueDOY));

for i = 1:numel(uniqueDOY)
    % Get all values for the same DOY across different years
    idx = chlorophyllTimeSeries.DOY == uniqueDOY(i);
    meanChl(i) = mean(chlorophyllTimeSeries.Chlorophyll_Avg(idx), 'omitnan');
end

% Plot mean climatology as black continuous line
plot(uniqueDOY, meanChl, 'k', 'LineWidth', 2);

% Formatting
xlabel('');
ylabel('Chlorophyll-a (mg m^{-3})');
title('MODIS Aqua - South Georgia');
ax = gca;
ax.FontSize = 20;
ax.XLim = [1 365];  % Ensure x-axis spans a full year
ax.XTick = [1, 32, 60, 91, 121, 152, 182, 213, 244, 274, 305, 335]; % Approx. middle of each month
ax.XTickLabels = {'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', ...
                  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'}; % Month labels
grid on;
hold off;
box on

chlorophyllTimeSeries = sortrows(chlorophyllTimeSeries, 'Date');

save('Chloa_MODIS_Aqua_Timeseries_South_Georgia_-58-50N_-41-26W.mat','chlorophyllTimeSeries')

%%

% Define threshold for bloom conditions
bloomThreshold = 0.75;  % mg m^-3

% Extract unique years and months
[years, months, ~] = ymd(timeVector);

% Preallocate matrices for results
numMonths = 12;
chl_mean = NaN(size(chlorophyll3D, 1), size(chlorophyll3D, 2), numMonths);
chl_90th = NaN(size(chlorophyll3D, 1), size(chlorophyll3D, 2), numMonths);
bloom_prob = NaN(size(chlorophyll3D, 1), size(chlorophyll3D, 2), numMonths);

% Loop over each month
for m = 1:numMonths
    % Find indices for the given month across all years
    monthIdx = find(months == m);
    
    if ~isempty(monthIdx)
        % Extract chlorophyll data for this month
        chl_monthly = chlorophyll3D(:,:,monthIdx);
        
        % Compute mean chlorophyll-a
        chl_mean(:,:,m) = mean(chl_monthly, 3, 'omitnan');
        
        % Compute 90th percentile
        chl_90th(:,:,m) = prctile(chl_monthly, 90, 3);
        
        % Compute bloom probability (fraction of time chl-a > bloomThreshold)
        bloom_prob(:,:,m) = mean(chl_monthly > bloomThreshold, 3, 'omitnan') * 100;  % Percentage
    end
end

% Save the climatology results for future analysis
save('MODIS_Chl_Climatology.mat', 'chl_mean', 'chl_90th', 'bloom_prob', 'latGrid', 'lonGrid',"timeVector");

% ============================
% 🌍 VISUALIZATION OF RESULTS
% ============================

monthsLabel = {'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'};

figure;
for m = 1:numMonths
    subplot(3,4,m);
    pcolor(lonGrid, latGrid, chl_mean(:,:,m)'); shading interp;
    colorbar;
    title(['Mean Chl-a (' monthsLabel{m} ')']);
    xlabel('Longitude'); ylabel('Latitude');
    %caxis([0 2]);  % Adjust color scale based on region (change if needed)
end
sgtitle('Mean Monthly Climatology of Chlorophyll-a');

figure;
for m = 1:numMonths
    subplot(3,4,m);
    pcolor(lonGrid, latGrid, chl_90th(:,:,m)'); shading interp;
    colorbar;
    title(['90th Percentile Chl-a (' monthsLabel{m} ')']);
    xlabel('Longitude'); ylabel('Latitude');
    %caxis([0 5]);  % Adjust based on max values
end
sgtitle('90th Percentile Chlorophyll-a');

figure;
for m = 1:numMonths
    subplot(3,4,m);
    pcolor(lonGrid, latGrid, bloom_prob(:,:,m)'); shading interp;
    colorbar;
    title(['Bloom Probability (%) - ' monthsLabel{m}]);
    xlabel('Longitude'); ylabel('Latitude');
    caxis([0 100]);  % Percentage
end
sgtitle('Historical Bloom Probability per Month');

%% VERSION TWO OF ALL THIS GRAPHS
% ============================
% 🌍 UPDATED VISUALIZATION
% ============================

% Define months to exclude (May, June, July)
excludedMonths = [5, 6, 7];

% Find the maximum values for log scaling
chl_max_mean = 12;%max(chl_mean(:), [], 'omitnan');
chl_max_90th = max(chl_90th(:), [], 'omitnan');

% Define log scale color limits dynamically
chl_mean_caxis = [log10(0.1), log10(chl_max_mean)];
chl_90th_caxis = [log10(0.1), log10(chl_max_90th)];

% Define month labels
monthsLabel = {'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'};

% Define bathymetry contour levels (modify these as needed)
bathymetry_levels = [-200, -500, -1000, -3000, -5000];

% Clip GEBCO bathymetry data to your region of interest
latIdx_bathy = find(latBathymetry >= latitudeLimits(1) & latBathymetry <= latitudeLimits(2));
lonIdx_bathy = find(lonBathymetry >= longitudeLimits(1) & lonBathymetry <= longitudeLimits(2));

latBathyROI = latBathymetry(latIdx_bathy);
lonBathyROI = lonBathymetry(lonIdx_bathy);

% Subset the elevation data (note: dimensions might need to be transposed depending on how GEBCO is structured)
elevationROI = elevation(lonIdx_bathy, latIdx_bathy);

% Create meshgrid for the bathymetry data
[XBath, YBath] = meshgrid(lonBathyROI, latBathyROI);

%% Mean Monthly Climatology (Log Scale)
figure;
plotIdx = 1;
for m = 1:12
    if ismember(m, excludedMonths)
        continue; % Skip May, June, July
    end
    
    subplot(3,3,plotIdx);
    h = pcolor(lonGrid, latGrid, (chl_mean(:,:,m))');
    %set(h, 'EdgeColor', 'none');
    shading interp;
    %colormap(cmocean('algae', 30));
    colormap(jet(30))
    colorBar = colorbar('eastoutside');
    colorBar.Label.String = 'Chlorophyll-a (mg m^-^3)';
    caxis([0 2]);
    
    hold on;
    [cs, h_bathy] = contour(XBath, YBath, elevationROI', bathymetry_levels, 'k', 'LineWidth', 1);
    h_bathy.LineWidth=0.5;
    h_bathy.FaceAlpha=0.8;
    %clabel(cs, h_bathy, 'FontSize', 8, 'Color', 'k');
    hold off;

    

    % Set tick labels to real values
    %colorBar.Ticks = log10([0.1, 0.3, 1, 3, chl_max_mean]);
    %colorBar.TickLabels = round(10.^colorBar.Ticks, 2);
    
    title(['Mean Chl-a (' monthsLabel{m} ')']);
    xlabel('Longitude'); ylabel('Latitude');
    plotIdx = plotIdx + 1;
    box on;
    axis tight
    ax=gca;
    ax.FontSize=14;
end
sgtitle('Mean Monthly Climatology of Chlorophyll-a','FontSize',20);

%% 90th Percentile Monthly Climatology (Log Scale)
figure;
plotIdx = 1;
for m = 1:12
    if ismember(m, excludedMonths)
        continue; % Skip May, June, July
    end
    
    subplot(3,3,plotIdx);
    h = pcolor(lonGrid, latGrid, log10(chl_90th(:,:,m))');
    set(h, 'EdgeColor', 'none'); shading interp;
    colormap(jet(30));
    
    colorBar = colorbar('eastoutside');
    colorBar.Label.String = 'Log_{10} Chlorophyll-a (mg m^-^3)';
    caxis(chl_90th_caxis);
    
    % Set tick labels to real values
    colorBar.Ticks = log10([0.1, 0.3, 1, 3, 10, chl_max_90th]);
    colorBar.TickLabels = round(10.^colorBar.Ticks, 2);
    
    title(['90th Percentile Chl-a (' monthsLabel{m} ')']);
    xlabel('Longitude'); ylabel('Latitude');
    plotIdx = plotIdx + 1;
end
sgtitle('90th Percentile Chlorophyll-a (Log Scale)');

%% Historical Bloom Probability Maps
figure;
plotIdx = 1;
for m = 1:12
    if ismember(m, excludedMonths)
        continue; % Skip May, June, July
    end
    
    subplot(3,3,plotIdx);
    h = pcolor(lonGrid, latGrid, bloom_prob(:,:,m)');
    set(h, 'EdgeColor', 'none'); shading interp;
    colormap(hot(10*2));
    
    colorBar = colorbar('eastoutside');
    colorBar.Label.String = 'Bloom Probability (%)';
    caxis([0 100]);
    
    title(['Bloom Probability (' monthsLabel{m} ')']);
    xlabel('Longitude'); ylabel('Latitude');
    plotIdx = plotIdx + 1;
end
sgtitle('Historical Bloom Probability per Month');
