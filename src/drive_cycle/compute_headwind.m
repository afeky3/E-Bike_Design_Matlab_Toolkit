function [v_headwind, v_crosswind] = compute_headwind(seg_heading, wind_speed_ms, wind_dir_rad)
%COMPUTE_HEADWIND Compute headwind and crosswind components along travel direction.
%   [v_headwind, v_crosswind] = compute_headwind(seg_heading, wind_speed_ms, wind_dir_rad)
%
%   Inputs:
%     seg_heading   - [N-1 × 1] travel direction per segment (rad, 0=North, CW)
%     wind_speed_ms - scalar, wind speed (m/s)
%     wind_dir_rad  - scalar, direction wind comes FROM (rad, 0=North, CW)
%
%   Outputs:
%     v_headwind  - [N-1 × 1] positive = headwind, negative = tailwind (m/s)
%     v_crosswind - [N-1 × 1] absolute crosswind component (m/s)

    % Wind blows TOWARD (from_dir + π)
    wind_toward = wind_dir_rad + pi;

    % Angle between wind vector and travel direction
    angle_diff = wind_toward - seg_heading;

    % Component along travel axis
    v_headwind = wind_speed_ms * cos(angle_diff);

    % Crosswind component (absolute value — direction doesn't matter for drag)
    v_crosswind = abs(wind_speed_ms * sin(angle_diff));
end
