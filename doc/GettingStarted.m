%% Getting Started with the E-Bike Design Toolkit
% This guide walks you through installing the toolbox, setting up your
% API key, and running a basic route-to-simulation workflow.

%% Installation
% Install the toolbox from the .mltbx file:
%
%   matlab.addons.toolbox.installToolbox('EBikeDesignToolkit.mltbx')
%
% Or double-click the .mltbx file in MATLAB's file browser.

%% Setting Up Your API Key
% The toolkit uses the Google Maps API for route planning. You need your
% own API key (free tier is sufficient for development).
%
% 1. Get a key at: https://console.cloud.google.com/apis/credentials
% 2. Enable these APIs: Directions, Maps JavaScript, Places (New), Routes
% 3. Store your key (only need to do this once per machine):

% ebike.set_api_key('YOUR_GOOGLE_MAPS_API_KEY')

%% Verify Installation
% Check that the toolbox is working:

cat = ebike.component_catalog();
fprintf('Catalog loaded: %d motors, %d batteries, %d controllers\n', ...
    length(cat.motors), length(cat.batteries), length(cat.controllers));

%% Quick Start: Generate a Drive Cycle
% Define your bike parameters and generate a drive cycle for a route.

inputs.max_speed_kmh = 25;
inputs.bike_mass_kg = 16;
inputs.rider_mass_kg = 75;
inputs.pedal_assist_level = 2;
inputs.regen_enabled = true;
inputs.wheel_radius_m = 0.34;
inputs.Cd = 1.0;
inputs.frontal_area_m2 = 0.5;
inputs.Cr = 0.005;

%%
% Generate the drive cycle (requires API key):
%
%   dc = ebike.generate_drive_cycle('Zewail City', 'Cairo University', inputs);

%% Run a Simulation
% Once you have a drive cycle, run the Simulink powertrain model:
%
%   % Add motor/battery parameters
%   inputs.motor_power_W = 500;
%   inputs.motor_voltage_V = 36;
%   inputs.motor_max_torque = 40;
%   inputs.motor_peak_eff = 0.86;
%   inputs.batt_capacity_Ah = 10;
%   inputs.batt_voltage_V = 36;
%   inputs.batt_R_int = 0.10;
%   inputs.SoC_init = 1.0;
%
%   results = ebike.run_simulation(dc, inputs);
%   fprintf('Range: %.1f km, Energy: %.0f Wh\n', results.range_km, results.E_used_Wh);

%% Component Sizing
% Find the optimal motor + battery combination for your design targets:
%
%   target.range_km = 20;
%   target.max_mass_kg = 8;
%   target.max_price_USD = 400;
%   target.priority = 'balanced';  % 'range' | 'efficiency' | 'cost' | 'balanced'
%
%   [best, all_combos] = ebike.size_optimizer(target, inputs, dc);

%% Thermal Analysis
% Verify battery and motor temperatures stay within safe limits:
%
%   thermal = ebike.thermal_analysis(dc, results, inputs);
%   fprintf('Battery peak: %.1f C, Motor peak: %.1f C\n', ...
%       thermal.T_batt_max, thermal.T_motor_max);

%% Launch the GUI
% For interactive use with a map-based route selector:
%
%   ebike.app()

%% Available Functions
% Type |help ebike| or see Contents.m for the full function list.
%
% * Drive cycle: |ebike.generate_drive_cycle|, |ebike.build_drive_cycle|
% * Simulation: |ebike.run_simulation|
% * Analysis: |ebike.thermal_analysis|, |ebike.size_optimizer|, |ebike.run_scenarios|
% * Catalog: |ebike.component_catalog|
% * Config: |ebike.set_api_key|, |ebike.get_api_key|

%% Need Help?
% * Check the examples/ folder for detailed demos
% * Run |help ebike.function_name| for any function's documentation
% * See doc/UserManual.md for the full user manual
% * Email: s-abdulrhman.elfeky@zewailcity.edu.eg for support

% Copyright 2026 Abdulrhman Elfeky. MIT License.
