%% User-Defined Region of Interest (Modify as Needed)
regionName = 'South Georgia';  % Change this for other regions
latitudeLimits = [-58 -cl50];     % Modify as needed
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
