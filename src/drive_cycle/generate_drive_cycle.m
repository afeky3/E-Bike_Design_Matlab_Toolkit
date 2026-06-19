function drive_cycle = generate_drive_cycle(origin, destination, user_inputs)
%GENERATE_DRIVE_CYCLE Full pipeline: route → elevation → weather → drive cycle.
%
%   drive_cycle = generate_drive_cycle(origin, destination, user_inputs)
%
%   Inputs:
%     origin      - start location (address or "lat,lon")
%     destination - end location (address or "lat,lon")
%     user_inputs - struct with fields:
%       .max_speed_kmh       - max assisted speed (default 25)
%       .pedal_assist_level  - 0, 1, 2, or 3
%       .regen_enabled       - true/false
%
%   Output:
%     drive_cycle - struct with time-series signals + scalars for Simulink
%
%   Example:
%     inputs.max_speed_kmh = 25;
%     inputs.pedal_assist_level = 2;
%     inputs.regen_enabled = true;
%     dc = generate_drive_cycle("Zewail City", "Cairo University", inputs);

    % Add paths
    this_dir = fileparts(mfilename('fullpath'));
    addpath(fullfile(this_dir, '..', 'api'));
    addpath(fullfile(this_dir, '..', '..', 'config'));

    % Input validation
    if isempty(origin) || isempty(destination)
        error('generate_drive_cycle:invalidInput', 'Origin and destination must be non-empty.');
    end
    if strcmp(strtrim(char(origin)), strtrim(char(destination)))
        error('generate_drive_cycle:sameLocation', 'Origin and destination must be different.');
    end
    if ~isfield(user_inputs, 'max_speed_kmh') || user_inputs.max_speed_kmh < 5 || user_inputs.max_speed_kmh > 45
        error('generate_drive_cycle:invalidSpeed', 'max_speed_kmh must be between 5 and 45.');
    end

    % Get API key
    api_key = get_api_key();

    fprintf('Step 1/5: Fetching route...\n');
    [polyline_encoded, steps, distance_m, ~] = get_route(origin, destination, api_key);
    fprintf('  Route found: %.1f km, %d steps\n', distance_m/1000, length(steps));

    fprintf('Step 2/5: Decoding polyline...\n');
    coords = decode_polyline(polyline_encoded);
    fprintf('  Decoded %d GPS points\n', size(coords, 1));

    fprintf('Step 3/5: Fetching elevation data...\n');
    elevation = get_elevation(coords);
    fprintf('  Elevation range: %.0f – %.0f m\n', min(elevation), max(elevation));

    fprintf('Step 4/5: Fetching weather data...\n');
    mid_idx = round(size(coords, 1) / 2);
    weather = get_weather(coords(mid_idx, 1), coords(mid_idx, 2));
    fprintf('  Wind: %.1f m/s from %0.f°, Temp: %.1f°C\n', ...
        weather.wind_speed_ms, weather.wind_dir_deg, weather.temperature_C);

    fprintf('Step 5/5: Building drive cycle...\n');
    [seg_dist, seg_slope, seg_heading, ~] = compute_segments(coords, elevation);
    % Pass elevation profile so build_drive_cycle can compute rho(altitude)
    user_inputs.elevation_profile = elevation;
    drive_cycle = build_drive_cycle(seg_dist, seg_slope, seg_heading, steps, weather, user_inputs);

    % Attach raw data for visualization
    drive_cycle.coords    = coords;
    drive_cycle.elevation = elevation;

    fprintf('\n=== Drive Cycle Generated ===\n');
    fprintf('  Total distance: %.2f km\n', drive_cycle.total_distance_km);
    fprintf('  Total time:     %.1f min (including %d stops)\n', ...
        drive_cycle.total_time_min, drive_cycle.n_stops);
    fprintf('  Air density:    %.4f kg/m³\n', drive_cycle.air_density);
    fprintf('  Battery derate: %.0f%%\n', drive_cycle.batt_derate * 100);
    fprintf('  Headwind range: %.1f to %.1f m/s\n', ...
        min(drive_cycle.v_headwind), max(drive_cycle.v_headwind));
end
