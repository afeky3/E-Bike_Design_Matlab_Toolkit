function eta = motor_eff_lookup(speed_ms, torque_Nm)
%MOTOR_EFF_LOOKUP Wrapper for Simulink MATLAB Function block compatibility.
    eta = ebike.motor_eff_lookup(speed_ms, torque_Nm);
end
