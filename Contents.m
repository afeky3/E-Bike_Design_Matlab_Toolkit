% E-Bike Design Toolkit
% Version 1.0.0 20-Jun-2026
%
% Route-aware e-bike drivetrain simulation and component sizing toolkit.
%
% Setup:
%   ebike.set_api_key     - Store your Google Maps API key
%   ebike.get_api_key     - Retrieve stored API key
%
% Drive Cycle:
%   ebike.generate_drive_cycle - Full pipeline: route -> elevation -> weather -> drive cycle
%   ebike.build_drive_cycle    - Assemble route data into uniform-timestep drive cycle
%   ebike.compute_segments     - Compute distance, slope, heading between GPS points
%   ebike.compute_headwind     - Headwind/crosswind from wind and travel direction
%   ebike.build_speed_profile  - Realistic speed profile from route steps
%
% API:
%   ebike.get_route        - Fetch route from Google Directions API
%   ebike.decode_polyline  - Decode Google encoded polyline
%   ebike.get_elevation    - Fetch elevation from Open-Topo-Data
%   ebike.get_weather      - Fetch weather from Open-Meteo
%
% Simulation:
%   ebike.run_simulation   - Run Simulink powertrain model
%   ebike.motor_eff_lookup - Motor efficiency map (2D interpolation)
%
% Analysis:
%   ebike.run_scenarios    - Multi-scenario comparison runner
%   ebike.size_optimizer   - Component sizing optimizer
%   ebike.thermal_analysis - Battery and motor thermal analysis
%   ebike.drivetrain_config - Drivetrain configurator with gear analysis
%   ebike.structural_loads  - Frame structural load analysis
%
% Catalog:
%   ebike.component_catalog - Pre-loaded component specifications
%
% App:
%   ebike.app              - Launch the GUI application
%
% Copyright 2026 Abdulrhman Elfeky. MIT License.
