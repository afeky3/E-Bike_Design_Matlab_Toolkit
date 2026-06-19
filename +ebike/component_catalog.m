function catalog = component_catalog()
%COMPONENT_CATALOG Pre-loaded specs for common e-bike retrofit components.
%   catalog = ebike.component_catalog()
%
%   Returns struct with fields:
%     .motors      - struct array of motor specifications
%     .batteries   - struct array of battery specifications
%     .controllers - struct array of controller specifications
%
%   Each motor has: name, type, power_W, voltage_V, max_torque_Nm,
%     peak_eff, omega_base, Kt, R_phase, k_iron, mass_kg, price_USD, notes
%
%   Each battery has: name, chemistry, Ah, voltage_V, n_series, n_parallel,
%     R0, R1, C1, R2, C2, peukert_n, mass_kg, price_USD, notes
%
%   See also: ebike.size_optimizer, ebike.run_simulation

    motors = struct();

    motors(1).name         = 'Bafang BBS02 750W (Mid-Drive)';
    motors(1).type         = 'mid-drive';
    motors(1).power_W      = 750;
    motors(1).voltage_V    = 48;
    motors(1).max_torque_Nm= 120;
    motors(1).peak_eff     = 0.87;
    motors(1).omega_base   = 60;
    motors(1).Kt           = 0.45;
    motors(1).R_phase      = 0.12;
    motors(1).k_iron       = 0.004;
    motors(1).mass_kg      = 3.9;
    motors(1).price_USD    = 180;
    motors(1).gear_ratio   = 4.5;
    motors(1).notes        = 'Popular mid-drive, uses bike gears, high torque';

    motors(2).name         = 'Bafang BBSHD 1000W (Mid-Drive)';
    motors(2).type         = 'mid-drive';
    motors(2).power_W      = 1000;
    motors(2).voltage_V    = 48;
    motors(2).max_torque_Nm= 160;
    motors(2).peak_eff     = 0.88;
    motors(2).omega_base   = 55;
    motors(2).Kt           = 0.50;
    motors(2).R_phase      = 0.10;
    motors(2).k_iron       = 0.005;
    motors(2).mass_kg      = 4.5;
    motors(2).price_USD    = 260;
    motors(2).gear_ratio   = 4.5;
    motors(2).notes        = 'High-power mid-drive, mountain/cargo use';

    motors(3).name         = 'Bafang RM G060 500W (Rear Hub)';
    motors(3).type         = 'hub';
    motors(3).power_W      = 500;
    motors(3).voltage_V    = 36;
    motors(3).max_torque_Nm= 40;
    motors(3).peak_eff     = 0.86;
    motors(3).omega_base   = 80;
    motors(3).Kt           = 0.35;
    motors(3).R_phase      = 0.15;
    motors(3).k_iron       = 0.005;
    motors(3).mass_kg      = 2.8;
    motors(3).price_USD    = 120;
    motors(3).gear_ratio   = 1.0;
    motors(3).notes        = 'Common rear hub, direct drive to wheel';

    motors(4).name         = 'MAC 500W Rear Hub';
    motors(4).type         = 'hub';
    motors(4).power_W      = 500;
    motors(4).voltage_V    = 36;
    motors(4).max_torque_Nm= 45;
    motors(4).peak_eff     = 0.88;
    motors(4).omega_base   = 75;
    motors(4).Kt           = 0.38;
    motors(4).R_phase      = 0.13;
    motors(4).k_iron       = 0.004;
    motors(4).mass_kg      = 3.2;
    motors(4).price_USD    = 145;
    motors(4).gear_ratio   = 1.0;
    motors(4).notes        = 'High efficiency hub, good regen';

    motors(5).name         = 'QS205 1500W Hub';
    motors(5).type         = 'hub';
    motors(5).power_W      = 1500;
    motors(5).voltage_V    = 72;
    motors(5).max_torque_Nm= 120;
    motors(5).peak_eff     = 0.91;
    motors(5).omega_base   = 90;
    motors(5).Kt           = 0.60;
    motors(5).R_phase      = 0.08;
    motors(5).k_iron       = 0.006;
    motors(5).mass_kg      = 5.5;
    motors(5).price_USD    = 220;
    motors(5).gear_ratio   = 1.0;
    motors(5).notes        = 'High power, 72V system, for speed builds';

    motors(6).name         = 'TSDZ2 500W (Mid-Drive, Torque Sensing)';
    motors(6).type         = 'mid-drive';
    motors(6).power_W      = 500;
    motors(6).voltage_V    = 36;
    motors(6).max_torque_Nm= 80;
    motors(6).peak_eff     = 0.85;
    motors(6).omega_base   = 65;
    motors(6).Kt           = 0.42;
    motors(6).R_phase      = 0.14;
    motors(6).k_iron       = 0.005;
    motors(6).mass_kg      = 3.4;
    motors(6).price_USD    = 160;
    motors(6).gear_ratio   = 4.0;
    motors(6).notes        = 'Natural pedal feel, torque sensor';

    motors(7).name         = 'Generic 250W Front Hub (EU Legal)';
    motors(7).type         = 'hub';
    motors(7).power_W      = 250;
    motors(7).voltage_V    = 36;
    motors(7).max_torque_Nm= 25;
    motors(7).peak_eff     = 0.83;
    motors(7).omega_base   = 85;
    motors(7).Kt           = 0.28;
    motors(7).R_phase      = 0.20;
    motors(7).k_iron       = 0.004;
    motors(7).mass_kg      = 2.1;
    motors(7).price_USD    = 65;
    motors(7).gear_ratio   = 1.0;
    motors(7).notes        = 'EU compliant 250W, 25 km/h assist limit';

    batteries = struct();

    batteries(1).name       = 'Generic 36V 10Ah Li-ion (NMC)';
    batteries(1).chemistry  = 'Li-ion (NMC)';
    batteries(1).Ah         = 10;
    batteries(1).voltage_V  = 36;
    batteries(1).n_series   = 10;
    batteries(1).n_parallel = 1;
    batteries(1).R0         = 0.10;
    batteries(1).R1         = 0.020; batteries(1).C1 = 500;
    batteries(1).R2         = 0.010; batteries(1).C2 = 5000;
    batteries(1).peukert_n  = 1.05;
    batteries(1).mass_kg    = 2.5;
    batteries(1).price_USD  = 120;
    batteries(1).cell_model = '18650 Samsung 25R';
    batteries(1).notes      = 'Entry-level retrofit, 360Wh';

    batteries(2).name       = 'Panasonic 36V 14Ah Li-ion (NMC)';
    batteries(2).chemistry  = 'Li-ion (NMC)';
    batteries(2).Ah         = 14;
    batteries(2).voltage_V  = 36;
    batteries(2).n_series   = 10;
    batteries(2).n_parallel = 1;
    batteries(2).R0         = 0.08;
    batteries(2).R1         = 0.015; batteries(2).C1 = 600;
    batteries(2).R2         = 0.008; batteries(2).C2 = 6000;
    batteries(2).peukert_n  = 1.04;
    batteries(2).mass_kg    = 3.2;
    batteries(2).price_USD  = 195;
    batteries(2).cell_model = '18650 NCR18650B';
    batteries(2).notes      = 'High capacity, Shimano-compatible shape';

    batteries(3).name       = 'Samsung 48V 13Ah (NMC)';
    batteries(3).chemistry  = 'Li-ion (NMC)';
    batteries(3).Ah         = 13;
    batteries(3).voltage_V  = 48;
    batteries(3).n_series   = 13;
    batteries(3).n_parallel = 1;
    batteries(3).R0         = 0.09;
    batteries(3).R1         = 0.018; batteries(3).C1 = 550;
    batteries(3).R2         = 0.009; batteries(3).C2 = 5500;
    batteries(3).peukert_n  = 1.05;
    batteries(3).mass_kg    = 3.6;
    batteries(3).price_USD  = 220;
    batteries(3).cell_model = '21700 Samsung 50S';
    batteries(3).notes      = '624Wh, good for 48V Bafang systems';

    batteries(4).name       = 'LiFePO4 48V 20Ah';
    batteries(4).chemistry  = 'LiFePO4';
    batteries(4).Ah         = 20;
    batteries(4).voltage_V  = 48;
    batteries(4).n_series   = 16;
    batteries(4).n_parallel = 1;
    batteries(4).R0         = 0.06;
    batteries(4).R1         = 0.012; batteries(4).C1 = 800;
    batteries(4).R2         = 0.006; batteries(4).C2 = 8000;
    batteries(4).peukert_n  = 1.03;
    batteries(4).mass_kg    = 5.8;
    batteries(4).price_USD  = 320;
    batteries(4).cell_model = 'LiFePO4 32700';
    batteries(4).notes      = '960Wh, 3000+ cycles, very stable thermally';

    batteries(5).name       = 'High-Power 72V 20Ah (NMC)';
    batteries(5).chemistry  = 'Li-ion (NMC)';
    batteries(5).Ah         = 20;
    batteries(5).voltage_V  = 72;
    batteries(5).n_series   = 20;
    batteries(5).n_parallel = 1;
    batteries(5).R0         = 0.07;
    batteries(5).R1         = 0.014; batteries(5).C1 = 700;
    batteries(5).R2         = 0.007; batteries(5).C2 = 7000;
    batteries(5).peukert_n  = 1.05;
    batteries(5).mass_kg    = 7.2;
    batteries(5).price_USD  = 480;
    batteries(5).cell_model = '21700 LG M50';
    batteries(5).notes      = '1440Wh, for QS205 high-power builds';

    batteries(6).name       = 'Budget 36V 7.8Ah (NMC)';
    batteries(6).chemistry  = 'Li-ion (NMC)';
    batteries(6).Ah         = 7.8;
    batteries(6).voltage_V  = 36;
    batteries(6).n_series   = 10;
    batteries(6).n_parallel = 1;
    batteries(6).R0         = 0.14;
    batteries(6).R1         = 0.025; batteries(6).C1 = 400;
    batteries(6).R2         = 0.012; batteries(6).C2 = 4000;
    batteries(6).peukert_n  = 1.07;
    batteries(6).mass_kg    = 2.0;
    batteries(6).price_USD  = 75;
    batteries(6).cell_model = '18650 Generic';
    batteries(6).notes      = 'Low cost entry, 281Wh, shorter lifespan';

    controllers = struct();

    controllers(1).name           = 'Generic Sine Wave 36V 15A';
    controllers(1).voltage_V      = 36;
    controllers(1).max_current_A  = 15;
    controllers(1).supports_regen = false;
    controllers(1).supports_FOC   = false;
    controllers(1).price_USD      = 25;
    controllers(1).notes          = 'Basic, low noise, no regen';

    controllers(2).name           = 'KT 36V/48V 25A (FOC)';
    controllers(2).voltage_V      = 48;
    controllers(2).max_current_A  = 25;
    controllers(2).supports_regen = true;
    controllers(2).supports_FOC   = true;
    controllers(2).price_USD      = 55;
    controllers(2).notes          = 'Popular, programmable, good regen';

    controllers(3).name           = 'Bafang BBS Controller 48V 30A';
    controllers(3).voltage_V      = 48;
    controllers(3).max_current_A  = 30;
    controllers(3).supports_regen = false;
    controllers(3).supports_FOC   = true;
    controllers(3).price_USD      = 0;
    controllers(3).notes          = 'Built into BBS02/BBSHD motor unit';

    controllers(4).name           = 'VESC 75V 300A (Advanced FOC)';
    controllers(4).voltage_V      = 75;
    controllers(4).max_current_A  = 300;
    controllers(4).supports_regen = true;
    controllers(4).supports_FOC   = true;
    controllers(4).price_USD      = 180;
    controllers(4).notes          = 'Open source, telemetry, highly configurable';

    controllers(5).name           = 'Sabvoton 72V 100A SVMC';
    controllers(5).voltage_V      = 72;
    controllers(5).max_current_A  = 100;
    controllers(5).supports_regen = true;
    controllers(5).supports_FOC   = true;
    controllers(5).price_USD      = 95;
    controllers(5).notes          = 'For high power QS builds, Bluetooth app';

    catalog.motors      = motors;
    catalog.batteries   = batteries;
    catalog.controllers = controllers;
end
