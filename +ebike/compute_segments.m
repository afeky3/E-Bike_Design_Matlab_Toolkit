function [seg_dist, seg_slope, seg_heading, cum_dist] = compute_segments(coords, elevation)
%COMPUTE_SEGMENTS Compute distance, slope, and heading between route points.
%   [seg_dist, seg_slope, seg_heading, cum_dist] = ebike.compute_segments(coords, elevation)
%
%   Inputs:
%     coords    - [Nx2] matrix [latitude, longitude] in degrees
%     elevation - [Nx1] vector of elevation (meters above sea level)
%
%   Outputs:
%     seg_dist    - [N-1 x 1] horizontal distance per segment (m)
%     seg_slope   - [N-1 x 1] slope per segment (rad)
%     seg_heading - [N-1 x 1] heading per segment (rad, 0=North CW)
%     cum_dist    - [N x 1] cumulative distance from start (m)
%
%   See also: ebike.build_drive_cycle, ebike.generate_drive_cycle

    N = size(coords, 1);
    seg_dist    = zeros(N-1, 1);
    seg_slope   = zeros(N-1, 1);
    seg_heading = zeros(N-1, 1);

    R = 6371000; % Earth radius (m)

    for i = 1:N-1
        lat1 = deg2rad(coords(i, 1));
        lon1 = deg2rad(coords(i, 2));
        lat2 = deg2rad(coords(i+1, 1));
        lon2 = deg2rad(coords(i+1, 2));

        dlat = lat2 - lat1;
        dlon = lon2 - lon1;

        % Haversine distance
        a = sin(dlat/2)^2 + cos(lat1)*cos(lat2)*sin(dlon/2)^2;
        seg_dist(i) = 2 * R * atan2(sqrt(a), sqrt(1-a));

        % Slope (rise / run)
        dz = elevation(i+1) - elevation(i);
        if seg_dist(i) > 0.1
            seg_slope(i) = atan2(dz, seg_dist(i));
        end

        % Heading (bearing)
        y = sin(dlon) * cos(lat2);
        x = cos(lat1)*sin(lat2) - sin(lat1)*cos(lat2)*cos(dlon);
        seg_heading(i) = atan2(y, x);
    end

    cum_dist = [0; cumsum(seg_dist)];
end
