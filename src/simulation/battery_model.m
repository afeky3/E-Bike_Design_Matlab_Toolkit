function [SoC, V_term, P_batt, I_batt, Q_heat] = battery_model(P_elec, SoC_prev, V1_prev, V2_prev, T_cell, params)
%BATTERY_MODEL  2RC Thevenin battery with Peukert, C-rate, SoH, thermal.
%
%  Circuit:  V_oc(SoC) - R0 - [R1||C1] - [R2||C2]  → terminals
%
%  States:
%    SoC      - state of charge (0–1)
%    V1       - voltage across RC pair 1 (polarization, fast ~τ1=30s)
%    V2       - voltage across RC pair 2 (diffusion, slow ~τ2=300s)
%
%  params struct fields:
%    Ah_nom      - nominal capacity (Ah)
%    V_nom       - nominal pack voltage (V)
%    n_series    - cells in series
%    n_parallel  - cells in parallel
%    R0          - series internal resistance (Ω)
%    R1, C1      - fast RC pair (polarization)
%    R2, C2      - slow RC pair (diffusion)
%    peukert_n   - Peukert exponent (Li-ion ≈1.05)
%    I_rated     - rated discharge current (A) for Peukert ref
%    SoH         - state of health 0–1 (capacity fade)
%    eta_coulomb - coulomb efficiency (charge/discharge) ≈0.99
%    derate      - temperature derating (from get_weather)
%    dt          - timestep (s)

    dt = params.dt;

    % ── Open-circuit voltage vs SoC (Li-ion NMC curve) ───────────────
    % Polynomial fit: V_oc = f(SoC), single cell (4.2V full, 3.0V empty)
    SoC_c = max(0, min(1, SoC_prev));
    V_oc_cell = 3.0 + 1.2*SoC_c - 0.3*SoC_c.^2 + 0.5*SoC_c.^3;
    V_oc = V_oc_cell * params.n_series;

    % ── Terminal current from power demand ───────────────────────────
    % V_term ≈ V_oc - I*R0 - V1 - V2 → solve for I
    % P = V_term * I  →  quadratic: R0*I² - (V_oc-V1_prev-V2_prev)*I + P = 0
    a_coef =  params.R0;
    b_coef = -(V_oc - V1_prev - V2_prev);
    c_coef =  P_elec;
    disc   = b_coef^2 - 4*a_coef*c_coef;
    if disc < 0, disc = 0; end
    % Choose smaller root (physically correct for normal operation)
    I_batt = (-b_coef - sqrt(disc)) / (2*a_coef);

    % ── Peukert capacity correction ──────────────────────────────────
    % C_eff = Ah_nom * (I_rated/|I|)^(n-1)  — reduces Ah at high current
    I_abs = abs(I_batt);
    if I_abs > 0.1
        C_eff = params.Ah_nom * params.SoH * params.derate * ...
                (params.I_rated / I_abs)^(params.peukert_n - 1);
    else
        C_eff = params.Ah_nom * params.SoH * params.derate;
    end
    C_eff = max(C_eff, params.Ah_nom * 0.5);  % floor at 50%

    % ── Coulomb efficiency ────────────────────────────────────────────
    if I_batt > 0  % discharging
        eta_c = 1.0;
    else           % charging (regen)
        eta_c = params.eta_coulomb;
    end

    % ── SoC integration ──────────────────────────────────────────────
    dSoC = -I_batt * eta_c * dt / (3600 * C_eff);
    SoC  = max(0, min(1, SoC_prev + dSoC));

    % ── RC dynamics (Euler) ──────────────────────────────────────────
    % dV1/dt = (I*R1 - V1) / τ1
    tau1  = params.R1 * params.C1;
    V1    = V1_prev + dt * (I_batt * params.R1 - V1_prev) / tau1;
    tau2  = params.R2 * params.C2;
    V2    = V2_prev + dt * (I_batt * params.R2 - V2_prev) / tau2;

    % ── Terminal voltage ─────────────────────────────────────────────
    V_term = V_oc - I_batt * params.R0 - V1 - V2;

    % ── Battery power (actual at terminals) ──────────────────────────
    P_batt = V_term * I_batt;

    % ── Heat generation ──────────────────────────────────────────────
    Q_heat = I_batt^2 * params.R0 + ...
             V1^2 / params.R1    + ...
             V2^2 / params.R2;
end
