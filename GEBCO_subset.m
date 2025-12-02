%% Load Global GEBCO Data
gebcoFile = '/Users/ep_pabtru/Library/CloudStorage/OneDrive-UniversityofSouthampton/Desktop_old/desktop 05052020/PhD/Databases/Gebco/GEBCO_2024.nc';
lat = ncread(gebcoFile, 'lat');
lon = ncread(gebcoFile, 'lon');
elevation = ncread(gebcoFile, 'elevation');

%% Define Region of Interest (Modify for Different Regions)
regionName = 'South Georgia';  % Change this for other regions
latitudeLimits = [-58 -50];     % Modify as needed
longitudeLimits = [-42 -26];    % Modify as needed

%% Subset the GEBCO Data for the Specified Region
latIdx = find(lat >= latitudeLimits(1) & lat <= latitudeLimits(2));
lonIdx = find(lon >= longitudeLimits(1) & lon <= longitudeLimits(2));

latSubset = lat(latIdx);
lonSubset = lon(lonIdx);
elevationSubset = elevation(lonIdx, latIdx);

%% Define NetCDF File Path Dynamically
ncFile = fullfile('/Users/ep_pabtru/Library/CloudStorage/OneDrive-UniversityofSouthampton/Desktop_old/OTE/TRICUSO/GEBCO South Georgia/', ...
                  ['GEBCO_' strrep(regionName, ' ', '_') '.nc']);

%% Create and Write to NetCDF
nccreate(ncFile, 'lat', 'Dimensions', {'lat', length(latSubset)});
nccreate(ncFile, 'lon', 'Dimensions', {'lon', length(lonSubset)});
nccreate(ncFile, 'elevation', 'Dimensions', {'lon', length(lonSubset), 'lat', length(latSubset)});

ncwrite(ncFile, 'lat', latSubset);
ncwrite(ncFile, 'lon', lonSubset);
ncwrite(ncFile, 'elevation', elevationSubset);

%% Visualize Bathymetry with Land Overlay
visualize_bathymetry(latSubset, lonSubset, elevationSubset, regionName);

%% Function: Visualize Bathymetry with Land Overlay
function visualize_bathymetry(lat, lon, elevation, regionName)
    figure;
    
    % ====== Initialize Map Projection ======
    m_proj('mercator', 'lon', [min(lon) max(lon)], 'lat', [min(lat) max(lat)]);

    % Create mesh grid for plotting
    [LonGrid, LatGrid] = meshgrid(lon, lat);

    % Plot bathymetry using pcolor
    h = m_pcolor(LonGrid, LatGrid, elevation');  
    shading interp;
    nColors=5000/100;
    colormap(flipud(cmocean('deep',nColors)));
    cl=colorbar;
    cl.FontSize=16;
    caxis([-5000 0]);  % Adjust depth range as needed
    
    % set (h, 'FaceAlpha', 0.85)
    % Add contour lines for better visualization
    hold on;
    m_contour(LonGrid, LatGrid, elevation', [-4000:1000:-1000, -500, -200], 'LineColor', 'k', 'LineWidth', 0.5);

    % ====== Overlay Land in Gray (Fixed) ======
    m_gshhs_i('patch', rgb('silver')); % Try 'gray' or 'k' if issues persist

    % Labels and formatting
    m_grid('box', 'fancy', 'tickdir', 'in', 'grid', 'on', ...
       'gridcolor', 'black', 'linestyle', ':', 'linewidth', 1.5, 'fontsize', 20);

    title(['Bathymetry of ', regionName],'FontSize',20);
    
    hold off;
end
