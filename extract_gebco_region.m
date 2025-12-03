function extract_gebco_region(gebcoFile, regionName, latitudeLimits, longitudeLimits, outputFolder, plotFlag)
% extract_gebco_region
% -------------------------------------------------------------
% Extracts a regional subset of GEBCO bathymetry and saves it
% as a standalone NetCDF. Optionally plots the bathymetry.
%
% USAGE:
% extract_gebco_region(...
%     'GEBCO_2024.nc', ...
%     'Porcupine Abyssal Plain', ...
%      [47.5 50], [-18 -15], ...
%      '/Users/pabtru/Desktop/GEBCO_ROI/', ...
%      true);
%
% INPUTS:
%   gebcoFile       – full path to GEBCO global file
%   regionName      – string name of region (affects output name)
%   latitudeLimits  – [latMin latMax]
%   longitudeLimits – [lonMin lonMax]
%   outputFolder    – folder to save subset NetCDF
%   plotFlag        – true/false (whether to plot the map)
%
% OUTPUT:
%   A NetCDF file saved as:
%       outputFolder/GEBCO_<regionName>.nc
%
% -------------------------------------------------------------

%% Load Global GEBCO Data
lat = ncread(gebcoFile, 'lat');
lon = ncread(gebcoFile, 'lon');
elevation = ncread(gebcoFile, 'elevation');

%% Subset the GEBCO Data for the Specified Region
latIdx = find(lat >= latitudeLimits(1) & lat <= latitudeLimits(2));
lonIdx = find(lon >= longitudeLimits(1) & lon <= longitudeLimits(2));

latSubset = lat(latIdx);
lonSubset = lon(lonIdx);
elevationSubset = elevation(lonIdx, latIdx);

%% Create Output NetCDF File Name
regionTag = strrep(regionName, ' ', '_');
ncFile = fullfile(outputFolder, ['GEBCO_' regionTag '.nc']);

%% Create and Write NetCDF
if exist(ncFile, 'file')
    delete(ncFile);
end

nccreate(ncFile, 'lat', 'Dimensions', {'lat', length(latSubset)});
nccreate(ncFile, 'lon', 'Dimensions', {'lon', length(lonSubset)});
nccreate(ncFile, 'elevation', 'Dimensions', {'lon', length(lonSubset), 'lat', length(latSubset)});

ncwrite(ncFile, 'lat', latSubset);
ncwrite(ncFile, 'lon', lonSubset);
ncwrite(ncFile, 'elevation', elevationSubset);

disp(['✔ Saved GEBCO subset to: ', ncFile]);

%% Optional Plotting
if plotFlag
    visualize_bathymetry(latSubset, lonSubset, elevationSubset, regionName);
end

end % end main function


%% ------------------------------------------------------------
% Helper Function: Bathymetry Visualisation
% ------------------------------------------------------------
function visualize_bathymetry(lat, lon, elevation, regionName)

figure('Color','w');

% Initialise map
m_proj('mercator','lon',[min(lon) max(lon)],'lat',[min(lat) max(lat)]);

[LonGrid, LatGrid] = meshgrid(lon, lat);

% Plot bathymetry
h = m_pcolor(LonGrid, LatGrid, elevation');
shading interp;
colormap(flipud(cmocean('deep', 50)));
caxis([-6000 0]);
cl = colorbar;
cl.Label.String = 'Elevation (m)';
cl.FontSize = 14;

hold on;

% Add bathymetry contours
m_contour(LonGrid, LatGrid, elevation', [-5000 -4000 -3000 -2000 -1000], ...
          'LineColor','k','LineWidth',0.5);

% Overlay land
m_gshhs_i('patch', [0.7 0.7 0.7]);

% Grid
m_grid('box','fancy','tickdir','in','linestyle',':','linewidth',1.2,'fontsize',14);

title(['Bathymetry of ', regionName],'FontSize',18);

hold off;

end
