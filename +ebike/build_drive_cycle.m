function drive_cycle = build_drive_cycle(seg_dist, seg_slope, seg_heading, steps, weather, user_inputs)
%BUILD_DRIVE_CYCLE Assemble all route data into a uniform-timestep drive cycle.
%   drive_cycle = ebike.build_drive_cycle(seg_dist, seg_slope, seg_heading, steps, weather, user_inputs)
%
%   Inputs:
%     seg_dist    - [N-1x1] horizontal distance per segment (m)
%     seg_slope   - [N-1x1] slope per segment (rad)
%     seg_heading - [N-1x1] heading per segment (rad)
%     steps       - struct array from get_route
%     weather     - struct from get_weather
%     user_inputs - struct with .max_speed_kmh, .pedal_assist_level, .regen_enabled
%
%   Output:
%     drive_cycle - struct with uniform-timestep signals for Simulink
%
%   See also: ebike.generate_drive_cycle, ebike.compute_segments

    dt = 1; % seconds
    max_speed_ms = user_inputs.max_speed_kmh / 3.6;
    total_dist   = sum(seg_dist);

    a_safe = 0.5;  % m/s^2

    [speed_vs_dist, dist_axis, stop_distances] = ebike.build_speed_profile(total_dist, steps, max_speed_ms);

    speed_real = speed_vs_dist;
    for k = 2:length(speed_real)
        dx   = dist_axis(k) - dist_axis(k-1);
        v_prev = speed_real(k-1);
        v_tgt  = speed_vs_dist(k);
        if v_tgt > v_prev
            v_max_safe = sqrt(v_prev^2 + 2*a_safe*dx);
            speed_real(k) = min(v_tgt, v_max_safe);
        else
            speed_real(k) = v_tgt;
        end
    end

    t_stop = 5;
    time_at_dist = zeros(size(dist_axis));

    for j = 2:length(dist_axis)
        dx = dist_axis(j) - dist_axis(j-1);
        v_avg = (speed_vs_dist(j) + speed_vs_dist(j-1)) / 2;
        if v_avg < 0.01
            time_at_dist(j) = time_at_dist(j-1) + t_stop;
        else
            time_at_dist(j) = time_at_dist(j-1) + dx / v_avg;
        end
    end

    total_time = time_at_dist(end);
    time_uniform = (0:dt:total_time)';

    speed_uniform        = interp1(time_at_dist, speed_real,     time_uniform, 'linear', 0);
    speed_target_uniform = interp1(time_at_dist, speed_vs_dist,  time_uniform, 'linear', 0);
    dist_uniform         = min(interp1(time_at_dist, dist_axis, time_uniform, 'linear', 'extrap'), total_dist);

    cum_seg_dist = [0; cumsum(seg_dist)];
    slope_at_bounds = [seg_slope; seg_slope(end)];
    slope_uniform = interp1(cum_seg_dist, slope_at_bounds, dist_uniform, 'previous', 'extrap');

    [v_hw_per_seg, v_cw_per_seg] = ebike.compute_headwind(seg_heading, weather.wind_speed_ms, weather.wind_dir_rad);
    v_hw_effective = v_hw_per_seg + 0.55 * v_cw_per_seg.^2 ./ max(abs(v_hw_per_seg) + max_speed_ms, 0.1);
    hw_at_bounds = [v_hw_effective; v_hw_effective(end)];
    headwind_uniform = interp1(cum_seg_dist, hw_at_bounds, dist_uniform, 'previous', 'extrap');
    cw_at_bounds = [v_cw_per_seg; v_cw_per_seg(end)];
    crosswind_uniform = interp1(cum_seg_dist, cw_at_bounds, dist_uniform, 'previous', 'extrap');

    R_air    = 287.05;
    P0       = weather.surface_pressure_Pa;
    T_K_base = weather.temperature_C + 273.15;
    H_scale  = 8500;

    if isfield(user_inputs, 'elevation_profile') && ...
       length(user_inputs.elevation_profile) == length(seg_dist)+1
        elev_seg = (user_inputs.elevation_profile(1:end-1) + ...
                    user_inputs.elevation_profile(2:end)) / 2;
        rho_seg  = (P0 ./ (R_air .* (T_K_base - 0.0065.*elev_seg))) .* ...
                   exp(-elev_seg / H_scale);
    else
        rho_seg = weather.air_density * ones(size(seg_dist));
    end
    rho_at_bounds = [rho_seg; rho_seg(end)];
    rho_uniform = interp1(cum_seg_dist, rho_at_bounds, dist_uniform, 'previous', 'extrap');

    Cr_default = 0.005;
    if isfield(user_inputs, 'Cr'), Cr_default = user_inputs.Cr; end
    Cr_seg = Cr_default * ones(size(seg_dist));
    cum_step = [0, cumsum([steps.distance_m])];
    for i = 1:length(steps)
        m = steps(i).maneuver;
        if contains(m, 'merge') || contains(m, 'highway')
            Cr_val = Cr_default * 0.85;
        elseif contains(m, 'turn') || contains(m, 'ramp')
            Cr_val = Cr_default * 1.15;
        else
            Cr_val = Cr_default;
        end
        d_start = cum_step(i); d_end = cum_step(i+1);
        seg_mask = (cum_seg_dist(1:end-1) >= d_start) & ...
                   (cum_seg_dist(1:end-1) <  d_end);
        Cr_seg(seg_mask) = Cr_val;
    end
    Cr_at_bounds  = [Cr_seg; Cr_seg(end)];
    Cr_uniform    = interp1(cum_seg_dist, Cr_at_bounds, dist_uniform, 'previous', 'extrap');

    drive_cycle.time          = time_uniform;
    drive_cycle.speed         = speed_uniform;
    drive_cycle.speed_target  = speed_target_uniform;
    drive_cycle.slope         = slope_uniform;
    drive_cycle.v_headwind    = headwind_uniform;
    drive_cycle.v_crosswind   = crosswind_uniform;
    drive_cycle.rho           = rho_uniform;
    drive_cycle.Cr            = Cr_uniform;
    drive_cycle.distance      = dist_uniform;

    drive_cycle.total_distance_km  = total_dist / 1000;
    drive_cycle.total_time_min     = total_time / 60;
    drive_cycle.dt                 = dt;
    drive_cycle.n_stops            = length(stop_distances);

    drive_cycle.T_ambient_C   = weather.temperature_C;
    drive_cycle.air_density   = weather.air_density;
    drive_cycle.batt_derate   = weather.batt_derate;
    drive_cycle.wind_speed_ms = weather.wind_speed_ms;
    drive_cycle.wind_dir_deg  = weather.wind_dir_deg;

    drive_cycle.pedal_assist_level = user_inputs.pedal_assist_level;
    drive_cycle.regen_enabled      = user_inputs.regen_enabled;
end
