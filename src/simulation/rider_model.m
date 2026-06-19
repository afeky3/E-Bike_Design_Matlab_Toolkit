function P_human = rider_model(v, slope, pal_level, params)
%RIDER_MODEL  Cadence-dependent human power contribution.
%
%  Models the rider's leg power as a function of:
%   - Cadence (pedal RPM) derived from speed and effective gear ratio
%   - Pedal assist level (0–3) — higher PAL means less rider effort
%   - Slope — rider naturally reduces effort on steep climbs
%
%  params struct fields:
%    R_wheel          - wheel radius (m)
%    crank_length     - crank arm length (m) ≈ 0.175
%    gear_ratio       - chainring/sprocket teeth ratio ≈ 2.5–4.5
%    P_rider_max      - rider peak power (W) — from user input
%    cadence_opt      - optimal cadence (RPM) ≈ 80–100
%    cadence_max      - maximum cadence (RPM) ≈ 130
%    pal_level        - 0=off, 1=low, 2=medium, 3=high

    % ── Cadence from speed ────────────────────────────────────────────
    % v (m/s) = omega_wheel * R_wheel
    % omega_wheel (rad/s) → RPM_wheel = omega_wheel * 60/(2π)
    % cadence = RPM_wheel * gear_ratio
    omega_wheel = v / max(params.R_wheel, 0.01);
    cadence_rpm = omega_wheel * params.gear_ratio * 60 / (2*pi);
    cadence_rpm = min(cadence_rpm, params.cadence_max);

    % ── Power-cadence curve (inverted parabola) ───────────────────────
    % Peak power at optimal cadence, drops to 0 at 0 and cadence_max
    if cadence_rpm > 0 && cadence_rpm < params.cadence_max
        c_norm = cadence_rpm / params.cadence_opt;
        % Gaussian-style bell curve
        P_cadence_factor = exp(-0.5 * (c_norm - 1)^2 / 0.25^2);
    else
        P_cadence_factor = 0;
    end

    % ── Slope factor: rider reduces effort above 5° ───────────────────
    slope_deg = slope * 180 / pi;
    if slope_deg > 5
        slope_factor = max(0, 1 - (slope_deg - 5) / 20);
    else
        slope_factor = 1.0;
    end

    % ── Pedal assist reduction ────────────────────────────────────────
    % PAL 0: rider does full effort
    % PAL 3: rider does minimal effort (motor carries load)
    pal_reduction = pal_level / 3 * 0.85;  % 0→0%  1→28%  2→57%  3→85%

    P_human = params.P_rider_max * P_cadence_factor * slope_factor * ...
              (1 - pal_reduction);

    P_human = max(0, P_human);
end
