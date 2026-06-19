%MAIN  Entry point for the E-Bike Range Estimator (backward compatible).
%   Run this file from GP_phase_2/ to launch the app.
%
%   Preferred usage with namespace:
%     ebike.app()

root = fileparts(mfilename('fullpath'));

% Add legacy paths for backward compatibility
addpath(fullfile(root, 'src', 'api'));
addpath(fullfile(root, 'src', 'drive_cycle'));
addpath(fullfile(root, 'src', 'simulation'));
addpath(fullfile(root, 'src', 'utils'));
addpath(fullfile(root, 'src', 'catalog'));
addpath(fullfile(root, 'src', 'analysis'));
addpath(fullfile(root, 'config'));
addpath(fullfile(root, 'gui'));
addpath(fullfile(root, 'models'));

EBikeApp();

