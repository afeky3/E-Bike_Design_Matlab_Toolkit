function [P_req, F_breakdown] = vehicle_dynamics(v, slope, v_hw, dv_dt, params)
%VEHICLE_DYNAMICS  Full force balance with rotational inertia, bearing friction.
%
%  params struct fields:
%    m_total       - total mass kg (bike + rider + battery)
%    Cd            - aerodynamic drag coefficient
%    A             - frontal area m²
%    Cr            - rolling resistance (road-surface dependent)
%    C_slip        - tire slip coefficient
%    C_bearing     - bearing viscous friction (N·s/m) ≈ 0.5–2.0
%    rho           - air density (kg/m³) — varies with altitude
%    g             - 9.81 m/s²
%    R_wheel       - wheel radius (m)
%    I_wheel       - wheel rotational inertia (kg·m²) ≈ 0.08 per wheel
%    n_wheels      - number of driven wheels (1 or 2 for dual kit)
%    I_motor_rotor - motor rotor inertia (kg·m²) ≈ 0.002 per motor
%    n_motors      - number of motors

    g = params.g;
    v_eff = v + v_hw;

    % ── Aerodynamic drag ─────────────────────────────────────────────
    F_aero = 0.5 * params.rho * params.Cd * params.A * ...
             v_eff^2 * sign(v_eff + 1e-6);

    % ── Rolling resistance ───────────────────────────────────────────
    F_roll = params.Cr * params.m_total * g * cos(slope) * sign(max(v,0) + 1e-6);

    % ── Tire slip loss ───────────────────────────────────────────────
    F_slip = params.C_slip * params.m_total * g * sign(max(v,0) + 1e-6);

    % ── Bearing (viscous) friction ────────────────────────────────────
    F_bearing = params.C_bearing * v;

    % ── Gravity ──────────────────────────────────────────────────────
    F_grav = params.m_total * g * sin(slope);

    % ── Translational inertia ─────────────────────────────────────────
    F_trans = params.m_total * dv_dt;

    % ── Rotational inertia of wheels + motor rotors ──────────────────
    % F_rot = (I_wheel*n_wheels + I_rotor*n_motors) / R_wheel² * dv/dt
    I_total_rot = params.I_wheel   * params.n_wheels + ...
                  params.I_motor_rotor * params.n_motors;
    F_rot = (I_total_rot / params.R_wheel^2) * dv_dt;

    % ── Total traction force ─────────────────────────────────────────
    F_total = F_aero + F_roll + F_slip + F_bearing + F_grav + F_trans + F_rot;

    % ── Required wheel power ─────────────────────────────────────────
    P_req = F_total * v;

    % ── Breakdown struct for diagnostics ─────────────────────────────
    F_breakdown.aero    = F_aero;
    F_breakdown.roll    = F_roll;
    F_breakdown.slip    = F_slip;
    F_breakdown.bearing = F_bearing;
    F_breakdown.grav    = F_grav;
    F_breakdown.inertia = F_trans + F_rot;
end
