function [v_headwind, v_crosswind] = compute_headwind(seg_heading, wind_speed_ms, wind_dir_rad)
%COMPUTE_HEADWIND Compute headwind and crosswind components along travel direction.
%   [v_headwind, v_crosswind] = ebike.compute_headwind(seg_heading, wind_speed_ms, wind_dir_rad)
%
%   Inputs:
%     seg_heading   - [N-1 x 1] travel direction per segment (rad, 0=North, CW)
%     wind_speed_ms - scalar, wind speed (m/s)
%     wind_dir_rad  - scalar, direction wind comes FROM (rad, 0=North, CW)
%
%   Outputs:
%     v_headwind  - [N-1 x 1] positive = headwind, negative = tailwind (m/s)
%     v_crosswind - [N-1 x 1] absolute crosswind component (m/s)
%
%   See also: ebike.build_drive_cycle

    wind_toward = wind_dir_rad + pi;
    angle_diff = wind_toward - seg_heading;
    v_headwind = wind_speed_ms * cos(angle_diff);
    v_crosswind = abs(wind_speed_ms * sin(angle_diff));
end
