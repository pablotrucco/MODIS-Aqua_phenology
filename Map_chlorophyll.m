% Emily chloa map
% You just need to define the paths to the GEBCO if you want to see the
% bathymetry (can modify the contour lines yourself or ask me how) or omitt
% it if you do not care.
% Also tried to see the progress of your ALR, matching in red to the
% period of the 8 day composite of CHLOA but seems weird. You will know
% better. Fix the path to your file too
% Also position yourself where you have the netcdf files
% Pretty much it. Let me know if you need more help.
% Working on a code that will help me to extract the actual values from
% wherever I want, so that too.

% Define the path to the GEBCO bathymetry data file

gebcoFile = '/path/to/gebco_file.nc';  % Update path as needed
gebcoFile = '/Users/pablotrucco/Library/CloudStorage/OneDrive-UniversityofSouthampton/Desktop_old/OTE/CHALKY/DY181/GEBCO Iceland Basin/gebco_2023_n68.2258_s44.5207_w-37.4778_e-4.1741.nc';

% Read GEBCO bathymetry data
latBathymetry = ncread(gebcoFile, 'lat');
lonBathymetry = ncread(gebcoFile, 'lon');
elevation = ncread(gebcoFile, 'elevation');

% Define study area boundaries
latitudeLimits = [-50 -55];
longitudeLimits = [-42 -36];

% Find indices for the lat/lon range within bathymetry data
latIdx = find(latBathymetry >= latitudeLimits(1) & latBathymetry <= latitudeLimits(2));
lonIdx = find(lonBathymetry >= longitudeLimits(1) & lonBathymetry <= longitudeLimits(2));

latBathymetrySubset = latBathymetry(latIdx);
lonBathymetrySubset = lonBathymetry(lonIdx);
elevationSubset = elevation(lonIdx, latIdx);

% Load waypoints with timestamps for plotting
% waypointsFile = '/path/to/waypoints_file.csv';  % Update path as needed
% waypointsFile = '/Users/pablotrucco/Library/CloudStorage/OneDrive-UniversityofSouthampton/Desktop_old/OTE/Emily/SF_ALR.csv';
% waypoints = readtable(waypointsFile);

% Load chlorophyll-a data files in directory
ncFiles = dir(fullfile('*.nc'));

% Plot settings
colorMap = cmocean('delta', 30);  % Choose color map for chlorophyll data
markerSize = 10;                  % Marker size for waypoints
fontSize = 16;                    % Font size for titles and labels

% Iterate over each .nc file
for i = 1:numel(ncFiles)
    
    % Extract filename and parse date range from it
    ncFile = ncFiles(i).name;
    dateStartStr = ncFile(12:19);
    dateEndStr = ncFile(21:28);
    dateStart = datetime(dateStartStr, 'InputFormat', 'yyyyMMdd');
    dateEnd = datetime(dateEndStr, 'InputFormat', 'yyyyMMdd');
    dateRangeText = sprintf('%s to %s', datestr(dateStart, 'dd-mmm-yyyy'), datestr(dateEnd, 'dd-mmm-yyyy'));

    % Filter waypoints within the current 8-day range
    % validWaypoints = waypoints(waypoints.DateTime_UTC_00_00_ >= dateStart & waypoints.DateTime_UTC_00_00_ <= dateEnd, :);
    % pastWaypoints = waypoints(waypoints.DateTime_UTC_00_00_ < dateStart, :);

    % Read chlorophyll-a data from the .nc file
    lat = double(ncread(ncFile, 'lat'));  
    lon = double(ncread(ncFile, 'lon'));  
    chlorophyllA = double(squeeze(ncread(ncFile, 'chlor_a')));  

    % Subset chlorophyll data to the study area
    latSubsetIdx = find(lat >= latitudeLimits(1) & lat <= latitudeLimits(2));
    lonSubsetIdx = find(lon >= longitudeLimits(1) & lon <= longitudeLimits(2));
    chlorophyllSubset = chlorophyllA(lonSubsetIdx, latSubsetIdx);
    [X, Y] = meshgrid(lon(lonSubsetIdx), lat(latSubsetIdx));

    % Plotting
    figure
    m_proj('mercator', 'lon', longitudeLimits, 'lat', latitudeLimits);

    % Plot Chlorophyll-a data with log scale
    m_pcolor(X, Y, log10(chlorophyllSubset'));
    shading flat;
    colormap(colorMap);
    colorBar = colorbar('eastoutside');
    colorBar.Label.String = 'Chlorophyll a (mg m^-^3)';
    caxis([log10(0.1) log10(30)]);
    colorBar.Ticks = log10([0.1, 0.3, 1, 3, 10, 30]);
    colorBar.TickLabels = round(10.^colorBar.Ticks, 1);
    colorBar.FontSize = fontSize;

    hold on;

    % Plot land areas
    m_gshhs_i('patch', rgb('silver'));

    % Add bathymetry contours
    [XBathymetry, YBathymetry] = meshgrid(lonBathymetrySubset, latBathymetrySubset);
    contourLevels = [-4000:1000:-1000, -500, -200];
    m_contour(XBathymetry, YBathymetry, elevationSubset', contourLevels, ...
              'LineColor', rgb('black'), 'LineWidth', 0.75);

       % Plot past waypoints in black (before the date range)
   % m_plot(pastWaypoints.AUV_position_lon, pastWaypoints.AUV_position_lat, 'o', ...
           'MarkerSize', markerSize, 'MarkerFaceColor', rgb('black'), 'MarkerEdgeColor', 'k', 'LineWidth', 1.5);
   
    % Plot valid waypoints in red (within the date range)
   % m_plot(validWaypoints.AUV_position_lon, validWaypoints.AUV_position_lat, 'o', ...
           'MarkerSize', markerSize, 'MarkerFaceColor', rgb('red'), 'MarkerEdgeColor', rgb('red'), 'LineWidth', 1.5);

    % Add map grid and title
    m_grid('box', 'fancy', 'tickdir', 'in', 'grid', 'on', 'GColor', rgb('red'), ...
           'GLineStyle', ':', 'GLineWidth', 1.5, 'FontSize', fontSize);
    title({'MODIS Aqua 8-day composite', dateRangeText}, 'FontSize', fontSize);
    
end
