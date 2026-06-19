function eta = motor_efficiency(speed_ms, torque_Nm)
%MOTOR_EFFICIENCY  Lookup motor efficiency from speed-torque map.
%   eta = motor_efficiency(speed_ms, torque_Nm)
%   Returns efficiency 0-1 for a typical 500W hub motor.
%
%   Map based on typical BLDC hub motor efficiency contours:
%   - Peak efficiency ~88% at mid-speed, mid-torque
%   - Drops at very low speed (high I²R losses)
%   - Drops at high torque near stall

    % Speed breakpoints (m/s) — 0 to 10 m/s (36 km/h)
    v_bp = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10];

    % Torque breakpoints (Nm) — 0 to 60 Nm
    T_bp = [0, 5, 10, 15, 20, 25, 30, 40, 50, 60];

    % Efficiency map [speed × torque] — rows = speed, cols = torque
    eta_map = [
    % T:  0     5     10    15    20    25    30    40    50    60
        0.00, 0.50, 0.55, 0.58, 0.60, 0.60, 0.58, 0.54, 0.48, 0.40;  % v=0
        0.00, 0.65, 0.72, 0.76, 0.78, 0.77, 0.75, 0.70, 0.63, 0.54;  % v=1
        0.00, 0.72, 0.79, 0.83, 0.84, 0.84, 0.82, 0.77, 0.70, 0.61;  % v=2
        0.00, 0.75, 0.82, 0.86, 0.87, 0.87, 0.85, 0.80, 0.73, 0.64;  % v=3
        0.00, 0.76, 0.83, 0.87, 0.88, 0.88, 0.86, 0.81, 0.74, 0.65;  % v=4
        0.00, 0.76, 0.83, 0.87, 0.88, 0.87, 0.85, 0.80, 0.73, 0.64;  % v=5
        0.00, 0.75, 0.82, 0.86, 0.87, 0.86, 0.84, 0.79, 0.72, 0.62;  % v=6
        0.00, 0.73, 0.80, 0.84, 0.85, 0.84, 0.82, 0.77, 0.70, 0.60;  % v=7
        0.00, 0.70, 0.77, 0.81, 0.82, 0.81, 0.79, 0.74, 0.67, 0.57;  % v=8
        0.00, 0.66, 0.73, 0.77, 0.78, 0.77, 0.75, 0.70, 0.63, 0.53;  % v=9
        0.00, 0.60, 0.67, 0.71, 0.72, 0.71, 0.69, 0.64, 0.57, 0.47;  % v=10
    ];

    % Clamp inputs to map bounds
    speed_ms  = max(0, min(speed_ms,  v_bp(end)));
    torque_Nm = max(0, min(torque_Nm, T_bp(end)));

    eta = interp2(T_bp, v_bp, eta_map, torque_Nm, speed_ms, 'linear');
    eta = max(0.01, min(eta, 0.99));
end
