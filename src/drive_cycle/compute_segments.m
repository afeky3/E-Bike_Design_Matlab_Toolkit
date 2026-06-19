function [seg_dist, seg_slope, seg_heading, cum_dist] = compute_segments(coords, elevation)
%COMPUTE_SEGMENTS Compute distance, slope, and heading between route points.
%   [seg_dist, seg_slope, seg_heading, cum_dist] = compute_segments(coords, elevation)
%
%   Inputs:
%     coords    - [N×2] matrix [latitude, longitude] in degrees
%     elevation - [N×1] vector of elevation (meters above sea level)
%
%   Outputs:
%     seg_dist    - [N-1 × 1] horizontal distance per segment (m)
%     seg_slope   - [N-1 × 1] road slope per segment (rad)
%     seg_heading - [N-1 × 1] travel bearing per segment (rad, 0=North, CW)
%     cum_dist    - [N-1 × 1] cumulative distance (m)

    R = 6371000; % Earth radius (m)

    lat1 = deg2rad(coords(1:end-1, 1));
    lat2 = deg2rad(coords(2:end, 1));
    dlat = deg2rad(diff(coords(:, 1)));
    dlon = deg2rad(diff(coords(:, 2)));

    % Haversine distance
    a = sin(dlat/2).^2 + cos(lat1).*cos(lat2).*sin(dlon/2).^2;
    seg_dist = R * 2 * atan2(sqrt(a), sqrt(1 - a));

    % Slope
    d_elev = diff(elevation);
    seg_slope = atan2(d_elev, seg_dist);
    seg_slope = max(min(seg_slope, 0.21), -0.21); % cap at ±12° (realistic e-bike limit)

    % Heading (bearing)
    x = sin(dlon) .* cos(lat2);
    y = cos(lat1).*sin(lat2) - sin(lat1).*cos(lat2).*cos(dlon);
    seg_heading = atan2(x, y); % rad, 0=North, CW positive

    % Cumulative distance
    cum_dist = cumsum(seg_dist);
end
