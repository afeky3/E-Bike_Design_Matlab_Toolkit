function [P_elec, P_mech, eta, T_motor_new, omega] = motor_model(v, P_req, T_motor, params)
%MOTOR_MODEL  BLDC hub motor with flux weakening, iron losses, thermal derating.
%
%  params struct fields:
%    R_wheel       - wheel radius (m)
%    P_rated       - rated power (W)
%    T_max         - max torque at base speed (Nm)
%    omega_base    - base (rated) speed (rad/s) = V_nom/Kt
%    Kt            - torque constant (Nm/A)
%    Ke            - back-EMF constant (V·s/rad)
%    R_phase       - phase resistance (Ω)
%    L_phase       - phase inductance (H) — for iron loss proxy
%    k_iron        - iron loss coefficient (W·s/rad)
%    pal_factor    - pedal assist load reduction (0–1)
%    eta_drivetrain- mechanical drivetrain efficiency
%    regen_on      - 0/1
%    regen_eff     - regen efficiency
%    P_motor_max   - absolute power cap (W)
%    T_thermal_tau - thermal time constant (s) ≈ 300s
%    T_ambient     - ambient temperature (°C)
%    T_max_motor   - max safe winding temp (°C) ≈ 120
%    dt            - timestep (s)

    % ── Angular velocity from wheel speed ────────────────────────────
    omega = v / max(params.R_wheel, 0.01);  % rad/s at wheel

    % ── Demand after pedal assist + drivetrain ────────────────────────
    P_demand = P_req * params.pal_factor / params.eta_drivetrain;
    P_prop   = min(max(P_demand, 0), params.P_motor_max);
    P_brake  = min(P_demand, 0);

    % ── Torque ───────────────────────────────────────────────────────
    if omega > 0.1
        T_demand = P_prop / omega;
    else
        T_demand = 0;
    end

    % ── Flux weakening: above base speed torque drops ─────────────────
    % T_available = T_max * (omega_base / omega) for omega > omega_base
    if omega > params.omega_base && params.omega_base > 0
        T_avail = params.T_max * (params.omega_base / omega);
    else
        T_avail = params.T_max;
    end
    T_actual = min(T_demand, T_avail);
    P_mech   = T_actual * omega;

    % ── Copper losses (I²R) ──────────────────────────────────────────
    if params.Kt > 0
        I_motor = T_actual / params.Kt;
    else
        I_motor = 0;
    end
    P_copper = 3 * I_motor^2 * params.R_phase;  % 3-phase

    % ── Iron losses (eddy + hysteresis, proportional to ω²) ──────────
    P_iron = params.k_iron * omega^2;

    % ── Thermal derating ─────────────────────────────────────────────
    % First-order thermal model: dT/dt = (P_loss - (T-T_amb)/R_th) / C_th
    % Simplified: use exponential approach to steady-state
    P_loss_total = P_copper + P_iron;
    T_steady     = params.T_ambient + P_loss_total * 0.15;  % ≈R_th=0.15 °C/W
    T_motor_new  = T_motor + params.dt * (T_steady - T_motor) / params.T_thermal_tau;
    T_motor_new  = min(T_motor_new, params.T_max_motor);

    % Thermal derating factor: linear from 100% at T_nom to 0% at T_max
    T_nom   = params.T_ambient + 20;
    if T_motor_new > T_nom
        therm_derate = max(0, 1 - (T_motor_new - T_nom) / ...
                          (params.T_max_motor - T_nom));
    else
        therm_derate = 1.0;
    end
    P_mech = P_mech * therm_derate;

    % ── Total electrical power ────────────────────────────────────────
    P_drive = P_mech + P_copper + P_iron;
    P_regen = P_brake * params.regen_eff * params.regen_on * params.eta_drivetrain;
    P_elec  = P_drive + P_regen;

    % ── Efficiency ───────────────────────────────────────────────────
    if P_mech > 1
        eta = P_mech / max(P_drive, 1);
    else
        eta = 0;
    end
    eta = max(0.01, min(0.99, eta));
end
