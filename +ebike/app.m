function app_handle = app()
%APP Launch the E-Bike Retrofit Range Estimator GUI.
%   ebike.app()
%   h = ebike.app()  % returns app handle
%
%   Opens the interactive GUI for route-aware e-bike simulation.
%   Requires a Google Maps API key (set with ebike.set_api_key first).
%
%   See also: ebike.set_api_key, ebike.generate_drive_cycle

    pkg_dir = fileparts(fileparts(mfilename('fullpath')));

    % Add paths needed by the GUI (it uses legacy function names internally)
    addpath(fullfile(pkg_dir, 'src', 'api'));
    addpath(fullfile(pkg_dir, 'src', 'drive_cycle'));
    addpath(fullfile(pkg_dir, 'src', 'simulation'));
    addpath(fullfile(pkg_dir, 'src', 'catalog'));
    addpath(fullfile(pkg_dir, 'src', 'analysis'));
    addpath(fullfile(pkg_dir, 'config'));
    addpath(fullfile(pkg_dir, 'gui'));
    addpath(fullfile(pkg_dir, 'models'));

    h = EBikeApp();

    if nargout > 0
        app_handle = h;
    end
end
