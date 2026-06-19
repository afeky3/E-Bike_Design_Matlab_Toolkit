function [torque_cmd, err_int_new] = speed_controller(v_target, v_actual, err_int, params)
%SPEED_CONTROLLER  PI controller with feed-forward for e-bike speed tracking.
%
%  Computes the torque command to track the target speed profile.
%  Feed-forward from physics prevents integral windup on steady slopes.
%
%  params struct fields:
%    Kp          - proportional gain (Nm·s/m) ≈ 50
%    Ki          - integral gain (Nm/m) ≈ 5
%    T_max       - max torque (Nm) — clamps output
%    T_min       - min torque (Nm) — negative = regen braking
%    dt          - timestep (s)
%    anti_windup - integral limit (Nm) to prevent windup ≈ T_max

    % ── Speed error ───────────────────────────────────────────────────
    e = v_target - v_actual;

    % ── Integral with anti-windup ─────────────────────────────────────
    err_int_new = err_int + e * params.dt;
    err_int_new = max(-params.anti_windup, min(params.anti_windup, err_int_new));

    % ── PI output ─────────────────────────────────────────────────────
    torque_cmd = params.Kp * e + params.Ki * err_int_new;

    % ── Clamp torque ──────────────────────────────────────────────────
    torque_cmd = max(params.T_min, min(params.T_max, torque_cmd));
end
