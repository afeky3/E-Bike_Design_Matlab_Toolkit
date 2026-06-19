function [polyline_encoded, steps, distance_m, duration_s] = get_route(origin, destination, api_key)
%GET_ROUTE Fetch cycling route from Google Directions API.
%   [polyline_encoded, steps, distance_m, duration_s] = get_route(origin, destination, api_key)
%
%   Inputs:
%     origin      - start location (address or "lat,lon")
%     destination - end location (address or "lat,lon")
%     api_key     - Google Maps API key
%
%   Outputs:
%     polyline_encoded - encoded polyline string
%     steps            - struct array with maneuver info per step
%     distance_m       - total route distance (meters)
%     duration_s       - estimated duration (seconds)

    url = "https://maps.googleapis.com/maps/api/directions/json";
    response = webread(url, 'origin', origin, 'destination', destination, ...
                       'mode', 'bicycling', 'key', api_key);

    % Bicycling data is unavailable in many regions — fall back to driving
    if strcmp(response.status, 'ZERO_RESULTS') || strcmp(response.status, 'NOT_FOUND')
        fprintf('  [Note] Bicycling route unavailable, falling back to driving mode.\n');
        response = webread(url, 'origin', origin, 'destination', destination, ...
                           'mode', 'driving', 'key', api_key);
    end

    % Check status
    if ~strcmp(response.status, 'OK')
        error('get_route:apiFail', 'Directions API returned: %s', response.status);
    end

    route = response.routes(1);
    leg = route.legs(1);

    polyline_encoded = route.overview_polyline.points;
    distance_m = leg.distance.value;
    duration_s = leg.duration.value;

    % Extract steps with maneuver info
    raw_steps = leg.steps;
    n_steps = length(raw_steps);
    steps = struct('distance_m', cell(1, n_steps), ...
                   'duration_s', cell(1, n_steps), ...
                   'maneuver', cell(1, n_steps), ...
                   'polyline', cell(1, n_steps));

    for i = 1:n_steps
        % Handle both struct array and cell array responses
        if iscell(raw_steps)
            s = raw_steps{i};
        else
            s = raw_steps(i);
        end
        steps(i).distance_m = s.distance.value;
        steps(i).duration_s = s.duration.value;
        steps(i).polyline   = s.polyline.points;

        if isfield(s, 'maneuver')
            steps(i).maneuver = string(s.maneuver);
        else
            steps(i).maneuver = "straight";
        end
    end
end
