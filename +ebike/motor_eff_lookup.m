function eta = motor_eff_lookup(speed_ms, torque_Nm)
%MOTOR_EFF_LOOKUP 500W BLDC hub motor efficiency map via 2D interpolation.
%   eta = ebike.motor_eff_lookup(speed_ms, torque_Nm)
%
%   Inputs:
%     speed_ms  - vehicle speed (m/s)
%     torque_Nm - motor torque demand (Nm)
%
%   Output:
%     eta - motor efficiency (0-1)
%
%   See also: ebike.run_simulation

    v_bp = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
    T_bp = [0, 5, 10, 15, 20, 25, 30, 40, 50, 60];

    eta_map = [
        0.00, 0.50, 0.55, 0.58, 0.60, 0.60, 0.58, 0.54, 0.48, 0.40;
        0.00, 0.65, 0.72, 0.76, 0.78, 0.77, 0.75, 0.70, 0.63, 0.54;
        0.00, 0.72, 0.79, 0.83, 0.84, 0.84, 0.82, 0.77, 0.70, 0.61;
        0.00, 0.75, 0.82, 0.86, 0.87, 0.87, 0.85, 0.80, 0.73, 0.64;
        0.00, 0.76, 0.83, 0.87, 0.88, 0.88, 0.86, 0.81, 0.74, 0.65;
        0.00, 0.76, 0.83, 0.87, 0.88, 0.87, 0.85, 0.80, 0.73, 0.64;
        0.00, 0.75, 0.82, 0.86, 0.87, 0.86, 0.84, 0.79, 0.72, 0.62;
        0.00, 0.73, 0.80, 0.84, 0.85, 0.84, 0.82, 0.77, 0.70, 0.60;
        0.00, 0.70, 0.77, 0.81, 0.82, 0.81, 0.79, 0.74, 0.67, 0.57;
        0.00, 0.66, 0.73, 0.77, 0.78, 0.77, 0.75, 0.70, 0.63, 0.53;
        0.00, 0.60, 0.67, 0.71, 0.72, 0.71, 0.69, 0.64, 0.57, 0.47;
    ];

    v = max(0, min(speed_ms,  v_bp(end)));
    T = max(0, min(torque_Nm, T_bp(end)));
    eta = interp2(T_bp, v_bp, eta_map, T, v, 'linear');
    eta = max(0.01, min(eta, 0.99));
end
