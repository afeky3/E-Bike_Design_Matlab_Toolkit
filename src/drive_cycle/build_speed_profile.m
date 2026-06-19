function [speed_vs_dist, dist_axis, stop_distances] = build_speed_profile(total_dist, steps, max_speed_ms)
%BUILD_SPEED_PROFILE Generate realistic e-bike speed profile from route steps.
%
%   Road classification by implied speed:
%     Urban   (<35 km/h) : use traffic speed + traffic-light stops every ~450m
%     Arterial(35-55km/h): max_speed with slow-downs at turns
%     Highway (>55 km/h) : max_speed flat (bike is speed-limited)

    a_accel = 0.6;   % m/s² (realistic loaded e-bike)
    a_decel = 1.2;   % m/s² (comfortable braking)

    full_stop_maneuvers = ["turn-sharp-left","turn-sharp-right", ...
                           "uturn-left","uturn-right", ...
                           "roundabout-left","roundabout-right"];
    slow_maneuvers      = ["turn-left","turn-right"];

    n   = length(steps);
    cum = [0, cumsum([steps.distance_m])];

    % ── Per-step implied speed and road class ─────────────────────────
    step_v    = zeros(1, n);
    step_type = strings(1, n);   % 'urban' | 'arterial' | 'highway'
    for i = 1:n
        if steps(i).distance_m > 5 && steps(i).duration_s > 1
            v_implied_kmh = steps(i).distance_m / steps(i).duration_s * 3.6;
        else
            v_implied_kmh = max_speed_ms * 3.6;
        end
        if v_implied_kmh < 35
            step_type(i) = 'urban';
            step_v(i)    = min(v_implied_kmh / 3.6, max_speed_ms);
        elseif v_implied_kmh < 55
            step_type(i) = 'arterial';
            step_v(i)    = max_speed_ms;
        else
            step_type(i) = 'highway';
            step_v(i)    = max_speed_ms;
        end
    end

    % ── Build distance axis and baseline speed ────────────────────────
    dist_axis     = (0:1:total_dist)';
    speed_vs_dist = max_speed_ms * ones(size(dist_axis));

    % Set per-step baseline
    for i = 1:n
        mask = dist_axis >= cum(i) & dist_axis < cum(i+1);
        speed_vs_dist(mask) = step_v(i);
    end

    % Smooth step changes between segments with accel/decel ramps
    for i = 1:n-1
        v_from = step_v(i);
        v_to   = step_v(i+1);
        if abs(v_from - v_to) < 0.3, continue; end  % negligible diff
        d_boundary = cum(i+1);

        if v_to < v_from
            % Decelerate approaching boundary
            d_ramp = (v_from^2 - v_to^2) / (2 * a_decel);
            d_start = d_boundary - d_ramp;
            mask = dist_axis >= d_start & dist_axis < d_boundary;
            d_rel = dist_axis(mask) - d_start;
            speed_vs_dist(mask) = min(speed_vs_dist(mask), ...
                sqrt(max(v_from^2 - 2*a_decel*d_rel, v_to^2)));
        else
            % Accelerate after boundary
            d_ramp = (v_to^2 - v_from^2) / (2 * a_accel);
            d_end  = d_boundary + d_ramp;
            mask = dist_axis >= d_boundary & dist_axis < d_end;
            d_rel = dist_axis(mask) - d_boundary;
            speed_vs_dist(mask) = min(speed_vs_dist(mask), ...
                sqrt(max(v_from^2 + 2*a_accel*d_rel, v_from^2)));
        end
    end

    % ── Collect all stop locations ────────────────────────────────────
    stop_distances = [];
    slow_with_speed = [];   % [dist, v_target]

    for i = 1:n
        d_at = cum(i+1);
        if ismember(steps(i).maneuver, full_stop_maneuvers)
            stop_distances(end+1) = d_at; %#ok<AGROW>
        elseif ismember(steps(i).maneuver, slow_maneuvers)
            v_tgt = step_v(i) * 0.30;
            slow_with_speed(end+1,:) = [d_at, v_tgt]; %#ok<AGROW>
        end

        % Traffic-light stops on urban segments
        % Spacing: ~300m in dense urban (<25 km/h), ~600m in light urban
        if step_type(i) == "urban" && steps(i).distance_m > 400
            if step_v(i) < 25/3.6
                light_spacing = 300;
            else
                light_spacing = 600;
            end
            n_lights = max(0, floor(steps(i).distance_m / light_spacing) - 1);
            spacing  = steps(i).distance_m / (n_lights + 1);
            for k = 1:n_lights
                stop_distances(end+1) = cum(i) + k * spacing; %#ok<AGROW>
            end
        end
    end
    stop_distances = sort(stop_distances);

    % ── Apply full stops ──────────────────────────────────────────────
    for i = 1:length(stop_distances)
        d_stop = stop_distances(i);
        % approach speed at this location
        idx_s  = max(1, min(round(d_stop), length(speed_vs_dist)));
        v_in   = speed_vs_dist(idx_s);
        if v_in < 0.5, continue; end
        d_dec  = v_in^2  / (2 * a_decel);
        d_acc  = max_speed_ms^2 / (2 * a_accel);

        for j = 1:length(dist_axis)
            d = dist_axis(j);
            if d >= (d_stop - d_dec) && d < d_stop
                speed_vs_dist(j) = min(speed_vs_dist(j), ...
                    sqrt(2 * a_decel * max(d_stop - d, 0)));
            elseif d >= d_stop && d < (d_stop + 1)
                speed_vs_dist(j) = 0;
            elseif d >= d_stop && d < (d_stop + d_acc)
                speed_vs_dist(j) = min(speed_vs_dist(j), ...
                    sqrt(2 * a_accel * max(d - d_stop, 0)));
            end
        end
    end

    % ── Apply slow-down zones ─────────────────────────────────────────
    for i = 1:size(slow_with_speed, 1)
        d_turn = slow_with_speed(i, 1);
        v_tgt  = slow_with_speed(i, 2);
        idx_s  = max(1, min(round(d_turn), length(speed_vs_dist)));
        v_in   = speed_vs_dist(idx_s);
        if v_in <= v_tgt, continue; end

        d_dec = (v_in^2  - v_tgt^2) / (2 * a_decel);
        d_acc = (max_speed_ms^2 - v_tgt^2) / (2 * a_accel);

        for j = 1:length(dist_axis)
            d = dist_axis(j);
            if d >= (d_turn - d_dec) && d < d_turn
                speed_vs_dist(j) = min(speed_vs_dist(j), ...
                    sqrt(max(v_tgt^2 + 2*a_decel*(d_turn - d), 0)));
            elseif d >= d_turn && d < (d_turn + d_acc)
                speed_vs_dist(j) = min(speed_vs_dist(j), ...
                    sqrt(max(v_tgt^2 + 2*a_accel*(d - d_turn), 0)));
            end
        end
    end

    % ── Initial acceleration from rest ────────────────────────────────
    for j = 1:length(dist_axis)
        v_start = sqrt(2 * a_accel * dist_axis(j));
        speed_vs_dist(j) = min(speed_vs_dist(j), v_start);
        if v_start >= max_speed_ms, break; end
    end

    speed_vs_dist = max(speed_vs_dist, 0);
end
