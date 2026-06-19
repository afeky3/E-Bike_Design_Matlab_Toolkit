%DEMO_DESIGNER_TOOLS Demonstrates all 6 bike designer features using the ebike namespace.
%   Run from GP_phase_2/ directory.

%% --- BASE INPUTS (shared across all demos) -----------------------------
base.max_speed_kmh      = 25;
base.bike_mass_kg       = 16;
base.rider_mass_kg      = 75;
base.wheel_radius_m     = 0.34;
base.Cd                 = 1.0;
base.frontal_area_m2    = 0.5;
base.Cr                 = 0.005;
base.C_bearing          = 1.0;
base.batt_capacity_Ah   = 10;
base.batt_voltage_V     = 36;
base.batt_R_int         = 0.10;
base.batt_R1            = 0.02;   base.batt_C1 = 500;
base.batt_R2            = 0.01;   base.batt_C2 = 5000;
base.batt_n_series      = 10;
base.batt_n_parallel    = 1;
base.batt_chemistry     = 'Li-ion (NMC)';
base.SoC_init           = 1.0;
base.batt_SoH           = 1.0;
base.peukert_n          = 1.05;
base.n_motors           = 1;
base.motor_power_W      = 500;
base.motor_voltage_V    = 36;
base.motor_max_torque   = 40;
base.motor_peak_eff     = 0.86;
base.motor_omega_base   = 80;
base.motor_Kt           = 0.35;
base.motor_R_phase      = 0.15;
base.motor_k_iron       = 0.005;
base.motor_T_tau        = 300;
base.motor_T_max_wind   = 120;
base.pedal_assist_level = 2;
base.regen_enabled      = true;
base.regen_efficiency   = 0.65;
base.C_slip             = 0.005;
base.eta_drivetrain     = 0.95;
base.P_rider_max        = 80;
base.gear_ratio         = 1.0;
base.cadence_opt        = 90;
base.cadence_max        = 130;
base.Kp_ctrl            = 50;
base.Ki_ctrl            = 5;
base.Vcutoff_cell       = 3.0;

%% --- 1. COMPONENT CATALOG ----------------------------------------------
fprintf('\n\n====================================\n');
fprintf('FEATURE 1: COMPONENT CATALOG\n');
fprintf('====================================\n');

cat = ebike.component_catalog();
fprintf('\nAvailable Motors (%d):\n', length(cat.motors));
for i = 1:length(cat.motors)
    m = cat.motors(i);
    fprintf('  %d. %-40s %4dW  $%3d  %.1fkg\n', ...
        i, m.name, m.power_W, m.price_USD, m.mass_kg);
end
fprintf('\nAvailable Batteries (%d):\n', length(cat.batteries));
for i = 1:length(cat.batteries)
    b = cat.batteries(i);
    fprintf('  %d. %-40s %2dAh %2dV  $%3d  %.1fkg\n', ...
        i, b.name, b.Ah, b.voltage_V, b.price_USD, b.mass_kg);
end

%% --- 2. MULTI-SCENARIO RUNNER ------------------------------------------
fprintf('\n\n====================================\n');
fprintf('FEATURE 2: MULTI-SCENARIO RUNNER\n');
fprintf('====================================\n');

% Generate one drive cycle to reuse (saves API calls)
dc = ebike.generate_drive_cycle('30.0444,31.2357', '30.0600,31.2200', base);

scenarios(1).name     = 'PAL 0 (No assist)';
scenarios(1).origin   = '30.0444,31.2357';
scenarios(1).destination = '30.0600,31.2200';
scenarios(1).override = struct('pedal_assist_level',0);

scenarios(2).name     = 'PAL 2 (Medium)';
scenarios(2).origin   = '30.0444,31.2357';
scenarios(2).destination = '30.0600,31.2200';
scenarios(2).override = struct('pedal_assist_level',2);

scenarios(3).name     = 'PAL 3 + Regen';
scenarios(3).origin   = '30.0444,31.2357';
scenarios(3).destination = '30.0600,31.2200';
scenarios(3).override = struct('pedal_assist_level',3,'regen_enabled',true);

scenarios(4).name     = 'Dual Motor';
scenarios(4).origin   = '30.0444,31.2357';
scenarios(4).destination = '30.0600,31.2200';
scenarios(4).override = struct('n_motors',2);

results_tbl = ebike.run_scenarios(scenarios, base);

%% --- 3. SIZING OPTIMIZER -----------------------------------------------
fprintf('\n\n====================================\n');
fprintf('FEATURE 3: COMPONENT SIZING OPTIMIZER\n');
fprintf('====================================\n');

% Target scaled to test route (3.5 km) -- optimizer finds best kit for 3km+ range
target.range_km      = 3;
target.max_mass_kg   = 10;
target.max_price_USD = 500;
target.priority      = 'balanced';

[best_kit, all_kits] = ebike.size_optimizer(target, base, dc);

%% --- 4. THERMAL ANALYSIS -----------------------------------------------
fprintf('\n\n====================================\n');
fprintf('FEATURE 4: THERMAL ANALYSIS\n');
fprintf('====================================\n');

sim_results = ebike.run_simulation(dc, base);
thermal = ebike.thermal_analysis(dc, sim_results, base);

%% --- 5. DRIVETRAIN CONFIGURATOR ----------------------------------------
fprintf('\n\n====================================\n');
fprintf('FEATURE 5: DRIVETRAIN CONFIGURATOR\n');
fprintf('====================================\n');

motor_cfg.type          = 'mid-drive';
motor_cfg.power_W       = 500;
motor_cfg.voltage_V     = 36;
motor_cfg.max_torque_Nm = 120;
motor_cfg.omega_base    = 65;
motor_cfg.Kt            = 0.42;

bike_cfg.wheel_radius_m   = 0.34;
bike_cfg.crank_length_m   = 0.175;
bike_cfg.chainring_teeth  = 42;
bike_cfg.cassette_teeth   = [11 13 15 18 21 25 30 34];
bike_cfg.total_mass_kg    = base.bike_mass_kg + base.rider_mass_kg + 4;

rider_cfg.mass_kg      = 75;
rider_cfg.P_max_W      = 80;
rider_cfg.cadence_opt  = 90;

dt_result = ebike.drivetrain_config(motor_cfg, bike_cfg, rider_cfg);

%% --- 6. STRUCTURAL LOADS -----------------------------------------------
fprintf('\n\n====================================\n');
fprintf('FEATURE 6: STRUCTURAL LOAD ANALYSIS\n');
fprintf('====================================\n');

motor_struct.type          = 'hub';
motor_struct.position      = 'rear';
motor_struct.power_W       = 500;
motor_struct.mass_kg       = 2.8;
motor_struct.max_torque_Nm = 40;

batt_struct.mass_kg = 2.5;

bike_struct.frame_mass_kg      = 10;
bike_struct.wheel_mass_kg_front= 1.2;
bike_struct.wheel_mass_kg_rear = 1.4;
bike_struct.rider_mass_kg      = 75;
bike_struct.wheelbase_m        = 1.04;
bike_struct.wheel_radius_m     = 0.34;
bike_struct.dropout_height_m   = 0.34;
bike_struct.chainstay_length_m = 0.44;
bike_struct.bb_x_m             = 0.40;
bike_struct.bb_height_m        = 0.30;
bike_struct.battery_x_m        = 0.35;
bike_struct.battery_z_m        = 0.55;
bike_struct.frame_cg_x         = 0.45;
bike_struct.frame_cg_z         = 0.60;
bike_struct.rider_cg_x         = 0.42;
bike_struct.rider_cg_z         = 1.05;

struct_result = ebike.structural_loads(motor_struct, batt_struct, bike_struct, dc, sim_results);

fprintf('\nAll 6 designer features demonstrated.\n');
