# E-Bike Design Toolkit — User Manual

**Version:** 1.0.0  
**Author:** Abdulrhman Elfeky  
**Affiliation:** Zewail City of Science and Technology, REE Department  
**Support:** s-abdulrhman.elfeky@zewailcity.edu.eg

---

## Table of Contents

1. [Introduction](#1-introduction)
2. [System Requirements](#2-system-requirements)
3. [Installation](#3-installation)
4. [API Key Setup](#4-api-key-setup)
5. [Quick Start](#5-quick-start)
6. [Using the GUI](#6-using-the-gui)
7. [Scripting API Reference](#7-scripting-api-reference)
8. [Component Catalog](#8-component-catalog)
9. [Drive Cycle Generation](#9-drive-cycle-generation)
10. [Simulink Simulation](#10-simulink-simulation)
11. [Thermal Analysis](#11-thermal-analysis)
12. [Component Sizing Optimizer](#12-component-sizing-optimizer)
13. [Multi-Scenario Comparison](#13-multi-scenario-comparison)
14. [Drivetrain Configuration](#14-drivetrain-configuration)
15. [Structural Loads Analysis](#15-structural-loads-analysis)
16. [Troubleshooting](#16-troubleshooting)
17. [FAQ](#17-faq)

---

## 1. Introduction

The E-Bike Design Toolkit is a MATLAB/Simulink-based tool for designing and simulating electric bicycle retrofit kits. It covers the full design workflow:

- Plan a real-world route using Google Maps
- Generate a physics-based drive cycle (speed, slope, wind, air density)
- Simulate the complete powertrain in Simulink (motor, battery, vehicle dynamics, rider)
- Validate thermal safety (battery and motor temperature)
- Optimize component selection (motor + battery sizing)
- Compare multiple scenarios and routes
- Analyze drivetrain gearing and structural loads

The toolkit supports both an interactive GUI (point-and-click) and a scripting API (for parametric studies and automation).

---

## 2. System Requirements

| Requirement | Minimum |
|-------------|---------|
| MATLAB | R2023b or later |
| Simulink | Required |
| Optimization Toolbox | Required |
| Operating System | Windows 10/11, macOS, Linux |
| Internet | Required for route/elevation/weather APIs |

---

## 3. Installation

### From .mltbx file (recommended)

Double-click `EBikeDesignToolkit.mltbx` in your file browser, or run:

```matlab
matlab.addons.toolbox.installToolbox('EBikeDesignToolkit.mltbx')
```

MATLAB automatically adds the toolbox to your path. All functions are accessible via the `ebike.*` namespace immediately.

### From source

```matlab
cd('path/to/GP_phase_2')
addpath(pwd)
```

### Verify installation

```matlab
cat = ebike.component_catalog();
fprintf('Installed: %d motors, %d batteries, %d controllers\n', ...
    length(cat.motors), length(cat.batteries), length(cat.controllers));
```

Expected output: `Installed: 7 motors, 6 batteries, 5 controllers`

---

## 4. API Key Setup

The toolkit uses three external APIs:

| API | Purpose | Key Required? |
|-----|---------|---------------|
| Google Maps (Directions + Places + Routes) | Route planning | Yes |
| Open-Topo-Data | Elevation profiles | No (free) |
| Open-Meteo | Weather conditions | No (free) |

### Getting a Google Maps API key

1. Go to https://console.cloud.google.com/apis/credentials
2. Create a new project (or select an existing one)
3. Click "Create Credentials" → "API Key"
4. Enable these APIs in your project:
   - Directions API
   - Places API (New)
   - Routes API
5. Copy the generated key (starts with `AIzaSy...`)

### Storing the key

#### Option A: In the GUI

1. Launch the app: `ebike.app()`
2. In the **Route** card at the top, paste your key into the "API Key" field
3. Click **Save**
4. The status shows "✓ Saved" — you're done

#### Option B: In the Command Window

```matlab
ebike.set_api_key('AIzaSyBxxxxxxxxxxxxxxxxxxxxxxxxx')
```

The key is stored in MATLAB preferences and persists across sessions. You only need to do this **once per machine**.

### Verifying the key

```matlab
key = ebike.get_api_key();
fprintf('Key stored: %s...%s\n', key{1}(1:8), key{1}(end-3:end));
```

---

## 5. Quick Start

A complete workflow in 5 lines:

```matlab
% 1. Define parameters
inputs.max_speed_kmh = 25;
inputs.bike_mass_kg = 16;
inputs.rider_mass_kg = 75;
inputs.pedal_assist_level = 2;
inputs.regen_enabled = true;
inputs.wheel_radius_m = 0.34;
inputs.Cd = 1.0;
inputs.frontal_area_m2 = 0.5;
inputs.Cr = 0.005;
inputs.motor_power_W = 500;
inputs.motor_voltage_V = 36;
inputs.motor_max_torque = 40;
inputs.motor_peak_eff = 0.86;
inputs.motor_omega_base = 150;
inputs.motor_Kt = 0.27;
inputs.motor_R_phase = 0.15;
inputs.motor_k_iron = 0.005;
inputs.batt_capacity_Ah = 10;
inputs.batt_voltage_V = 36;
inputs.batt_R_int = 0.10;
inputs.SoC_init = 1.0;

% 2. Generate drive cycle from a real route
dc = ebike.generate_drive_cycle('Zewail City', 'Cairo University', inputs);

% 3. Run Simulink powertrain simulation
results = ebike.run_simulation(dc, inputs);
fprintf('Range: %.1f km | Energy: %.0f Wh\n', results.range_km, results.E_used_Wh);

% 4. Check thermal safety
thermal = ebike.thermal_analysis(dc, results, inputs);

% 5. Optimize components
target.range_km = 20;
target.max_mass_kg = 8;
target.max_price_USD = 400;
target.priority = 'balanced';
[best, all_combos] = ebike.size_optimizer(target, inputs, dc);
```

---

## 6. Using the GUI

Launch the app:

```matlab
ebike.app()
```

### Tab 1: Simulator

The main tab has these sections (top to bottom):

#### Route Card
- **API Key field** — paste and save your Google Maps key here
- **Open Map** — opens a browser-based map where you pick start and destination
- After confirming the route, the app shows Start/End addresses

#### Bike & Rider Card
- Bike weight, rider weight, max speed, wheel radius
- Aerodynamic coefficients (Cd, frontal area, Cr)

#### Battery Card
- Capacity (Ah), voltage, internal resistance
- Chemistry type, series/parallel cells, SoH, Peukert exponent

#### Motor & Controller Card
- Power, voltage, max torque, efficiency
- Omega base, Kt, R_phase, iron loss coefficient
- Number of motors, pedal assist level, regen on/off

#### Run Button
Click **Run Simulation** to execute the full pipeline:
1. Generates drive cycle from your selected route
2. Runs Simulink model
3. Displays results (range, energy, time, efficiency)
4. Plots speed profile and SoC curve

### Tab 2: Scenarios

Compare multiple routes or configurations side by side:
1. Fill in scenario name, origin, destination, and parameters
2. Click **Add** to queue it
3. Repeat for other scenarios
4. Click **Run All** — results appear in the comparison table

---

## 7. Scripting API Reference

All public functions are in the `ebike` namespace:

| Function | Purpose |
|----------|---------|
| `ebike.set_api_key(key)` | Store Google Maps API key |
| `ebike.get_api_key()` | Retrieve stored API key |
| `ebike.generate_drive_cycle(origin, dest, inputs)` | Full route → drive cycle pipeline |
| `ebike.build_drive_cycle(seg_dist, seg_slope, seg_heading, steps, weather, inputs)` | Build drive cycle from pre-computed segments |
| `ebike.run_simulation(dc, inputs)` | Run Simulink powertrain model |
| `ebike.thermal_analysis(dc, results, inputs)` | Battery & motor thermal check |
| `ebike.size_optimizer(target, inputs, dc)` | Find optimal motor + battery |
| `ebike.run_scenarios(scenarios, inputs)` | Multi-scenario comparison |
| `ebike.component_catalog()` | Get pre-loaded component specs |
| `ebike.drivetrain_config(motor, bike, rider)` | Gear/drivetrain analysis |
| `ebike.structural_loads(motor, battery, bike, dc, results)` | Frame structural analysis |
| `ebike.app()` | Launch interactive GUI |

### Lower-level functions (used internally, but accessible):

| Function | Purpose |
|----------|---------|
| `ebike.get_route(origin, dest, key)` | Google Directions API call |
| `ebike.decode_polyline(encoded)` | Decode Google polyline to coordinates |
| `ebike.get_elevation(coords)` | Fetch elevation from Open-Topo-Data |
| `ebike.get_weather(lat, lon)` | Fetch weather from Open-Meteo |
| `ebike.compute_segments(coords, elevation)` | Compute distance, slope, heading |
| `ebike.compute_headwind(heading, wind_speed, wind_dir)` | Wind projection |
| `ebike.build_speed_profile(total_dist, steps, max_speed)` | Realistic speed profile |
| `ebike.motor_eff_lookup(speed_ms, torque_Nm)` | Motor efficiency 2D map |

---

## 8. Component Catalog

The toolkit includes a built-in catalog of real components:

```matlab
cat = ebike.component_catalog();
```

### Motors (7 entries)

Each motor has: `name`, `power_W`, `voltage_V`, `max_torque_Nm`, `peak_eff`, `mass_kg`, `price_USD`, `type` (hub/mid-drive)

### Batteries (6 entries)

Each battery has: `name`, `capacity_Ah`, `voltage_V`, `R_int_ohm`, `mass_kg`, `price_USD`, `chemistry`

### Controllers (5 entries)

Each controller has: `name`, `max_current_A`, `voltage_V`, `price_USD`

### Example: browse motors

```matlab
cat = ebike.component_catalog();
for i = 1:length(cat.motors)
    m = cat.motors(i);
    fprintf('%s: %dW, %dV, %.1fNm, $%d, %.1fkg\n', ...
        m.name, m.power_W, m.voltage_V, m.max_torque_Nm, m.price_USD, m.mass_kg);
end
```

---

## 9. Drive Cycle Generation

The drive cycle pipeline converts a real-world route into time-series signals for simulation.

### Pipeline stages:

```
Origin/Destination
       │
       ▼
┌─────────────────┐
│  Google Maps API │  → polyline, steps (distance, duration, maneuvers)
└────────┬────────┘
         ▼
┌─────────────────┐
│ Decode Polyline  │  → lat/lon coordinates
└────────┬────────┘
         ▼
┌─────────────────┐
│  Elevation API   │  → elevation at each point
└────────┬────────┘
         ▼
┌─────────────────┐
│   Weather API    │  → wind speed/direction, temperature, air density
└────────┬────────┘
         ▼
┌─────────────────┐
│ Compute Segments │  → distance, slope, heading per segment
└────────┬────────┘
         ▼
┌─────────────────┐
│  Speed Profile   │  → realistic speed with acceleration/braking/stops
└────────┬────────┘
         ▼
┌─────────────────┐
│  Drive Cycle     │  → uniform 1Hz time-series (speed, slope, wind, rho)
└─────────────────┘
```

### Drive cycle output fields:

| Field | Description | Units |
|-------|-------------|-------|
| `time` | Time vector | s |
| `speed` | Vehicle speed | m/s |
| `slope` | Road gradient | rad |
| `v_headwind` | Headwind component | m/s |
| `v_crosswind` | Crosswind component | m/s |
| `rho` | Air density | kg/m³ |
| `T_ambient_C` | Ambient temperature | °C |
| `total_distance_km` | Route length | km |
| `total_time_min` | Trip duration | min |

### Speed profile features:

- Acceleration/deceleration with realistic jerk limits
- Stops at traffic signals and turns (based on maneuver type)
- Speed reduction for curves (turn-left, turn-right, roundabout)
- Full stop for U-turns
- Respects max assisted speed setting

---

## 10. Simulink Simulation

The Simulink model (`EBikeModel.slx`) contains 5 interconnected subsystems:

### Architecture:

```
┌──────────────────┐     ┌─────────────────┐     ┌───────────┐
│ Vehicle Dynamics │◄────│ Speed Controller │◄────│ Drive Cycle│
│ (forces, accel.) │     │  (PI + limits)   │     │  (input)   │
└───────┬──────────┘     └────────┬────────┘     └───────────┘
        │                         │
        ▼                         ▼
┌──────────────────┐     ┌─────────────────┐
│   Rider Model    │     │   Motor Model   │
│ (pedal torque)   │     │ (eff map, I²R)  │
└──────────────────┘     └────────┬────────┘
                                  │
                                  ▼
                         ┌─────────────────┐
                         │  Battery Model  │
                         │ (2RC Thevenin)  │
                         └─────────────────┘
```

### Battery model (2RC Thevenin with Peukert):

- Open-circuit voltage as function of SoC
- Two RC time constants (fast electrochemical + slow diffusion)
- Internal resistance varying with SoC and temperature
- Peukert effect for capacity loss at high C-rates
- State of Charge integration

### Motor model:

- 2D efficiency lookup table (speed × torque)
- Torque-speed envelope limiting
- Iron losses and copper losses separated
- Regenerative braking capability

### Simulation outputs:

| Field | Description | Units |
|-------|-------------|-------|
| `time` | Time vector | s |
| `speed` | Actual vehicle speed | m/s |
| `SoC` | Battery state of charge | 0–1 |
| `I_batt` | Battery current | A |
| `V_batt` | Battery terminal voltage | V |
| `P_batt` | Battery power | W |
| `P_motor` | Motor mechanical power | W |
| `T_motor` | Motor torque | Nm |
| `Q_heat` | Battery heat generation | W |
| `E_used_Wh` | Total energy consumed | Wh |
| `range_km` | Estimated range | km |
| `Wh_per_km` | Energy efficiency | Wh/km |
| `avg_eff` | Average motor efficiency | 0–1 |

### Running a simulation:

```matlab
results = ebike.run_simulation(dc, inputs);

% Plot results
figure;
subplot(2,1,1); plot(results.time/60, results.speed*3.6); ylabel('Speed (km/h)');
subplot(2,1,2); plot(results.time/60, results.SoC*100); ylabel('SoC (%)');
xlabel('Time (min)');
```

---

## 11. Thermal Analysis

Validates that battery and motor temperatures stay within safe limits.

### Battery thermal model:

- **Type:** Lumped parameter (single-node)
- **Heat generation:** I²R + RC losses from simulation
- **Heat dissipation:** Natural convection to ambient (thermal resistance R_th)
- **Equation:** `m*Cp*dT/dt = Q_gen - (T_cell - T_amb)/R_th`

### Capacity derating curve:

The battery's usable capacity varies with temperature:

| Cell Temperature | Available Capacity |
|-----------------|-------------------|
| -20°C | 55% |
| 0°C | 75% |
| 20°C | 98% |
| 35°C | 100% (optimal) |
| 45°C | 92% |
| 65°C | 65% |

This models reduced ion mobility in cold and accelerated degradation in heat.

### Motor thermal model:

- **Type:** First-order time constant
- **Heat source:** Power losses (electrical input – mechanical output)
- **Thermal resistance:** Winding → case → ambient

### Usage:

```matlab
thermal = ebike.thermal_analysis(dc, results, inputs);

% Key outputs
fprintf('Battery peak: %.1f°C (limit: %.0f°C)\n', thermal.T_batt_max, thermal.T_batt_limit);
fprintf('Motor peak: %.1f°C (limit: %.0f°C)\n', thermal.T_motor_max, thermal.T_motor_limit);
fprintf('Average capacity available: %.0f%%\n', thermal.avg_derate * 100);
```

### Output plots (4 subplots):

1. **Battery core temperature** vs time — with safe limit line
2. **Motor winding temperature** vs time — with max winding limit
3. **Thermal capacity derating** vs time — shows effective battery capacity %
4. **Battery temp along route** — elevation profile colored by battery temperature (identifies thermal hotspots on hills)

### Warnings generated:

- `CRITICAL` — battery exceeded damage threshold (60°C)
- `WARNING` — battery exceeded safe limit (45°C) with time-to-exceedance
- `WARNING` — motor winding approaching limit (>90% of max)
- Active cooling requirement estimated when passive is insufficient

---

## 12. Component Sizing Optimizer

Sweeps all motor/battery combinations from the catalog to find the optimal kit.

### Usage:

```matlab
target.range_km = 20;        % minimum range required
target.max_mass_kg = 8;      % max kit mass (motor + battery)
target.max_price_USD = 400;  % budget constraint
target.priority = 'balanced'; % optimization priority

[best, all_combos] = ebike.size_optimizer(target, inputs, dc);
```

### Priority modes:

| Priority | Optimization goal |
|----------|------------------|
| `'range'` | Maximize range (largest battery, efficient motor) |
| `'efficiency'` | Minimize Wh/km (best motor efficiency at operating point) |
| `'cost'` | Minimize total kit price |
| `'balanced'` | Weighted score across range, efficiency, mass, cost |

### How it works:

1. Loads all motors and batteries from catalog
2. Filters combinations that exceed mass or price constraints
3. Runs a Simulink simulation for each valid combination
4. Scores based on priority mode
5. Returns the best option and a ranked table of all valid combos

### Output:

```matlab
fprintf('Best: %s + %s\n', best.motor_name, best.battery_name);
fprintf('Range: %.1f km | Mass: %.1f kg | Cost: $%d\n', ...
    best.range_km, best.kit_mass_kg, best.kit_price_USD);
```

---

## 13. Multi-Scenario Comparison

Compare different routes, assist levels, or component choices:

```matlab
scenarios(1).name = 'Flat Route';
scenarios(1).origin = 'Zewail City';
scenarios(1).destination = 'Sheikh Zayed';
scenarios(1).SoC_init = 1.0;

scenarios(2).name = 'Hilly Route';
scenarios(2).origin = 'Zewail City';
scenarios(2).destination = 'Cairo University';
scenarios(2).SoC_init = 1.0;

scenarios(3).name = 'Economy Mode';
scenarios(3).origin = 'Zewail City';
scenarios(3).destination = 'Cairo University';
scenarios(3).SoC_init = 1.0;
scenarios(3).override.pedal_assist_level = 1;  % lower assist

results_table = ebike.run_scenarios(scenarios, inputs);
disp(results_table);
```

### Output table columns:

| Column | Description |
|--------|-------------|
| Name | Scenario label |
| Range_km | Achievable range |
| SoC_start / SoC_end | Battery state |
| Energy_Wh | Total consumed |
| Wh_per_km | Efficiency |
| Trip_min | Duration |
| Avg_eta | Average motor efficiency |
| Peak_W | Peak power draw |
| Human_Wh | Rider energy contribution |
| Distance_km | Route length |

---

## 14. Drivetrain Configuration

Analyzes gear ratios for mid-drive or hub motor setups:

```matlab
motor.type = 'mid-drive';
motor.power_W = 500;
motor.voltage_V = 36;
motor.max_torque_Nm = 80;
motor.omega_base = 150;
motor.Kt = 0.27;

bike.wheel_radius_m = 0.34;
bike.crank_length_m = 0.175;
bike.chainring_teeth = 42;
bike.cassette_teeth = [11, 13, 15, 18, 21, 25, 30, 34];
bike.total_mass_kg = 95;

rider.mass_kg = 75;
rider.P_max_W = 150;
rider.cadence_opt = 80;

dt = ebike.drivetrain_config(motor, bike, rider);
```

### Analysis includes:

- Gear ratio table (speed at each gear for given cadence)
- Torque at wheel per gear
- Optimal gear selection for target speed
- Hill climbing capability (max gradient per gear)
- Chain tension and wear estimates

---

## 15. Structural Loads Analysis

Verifies the bicycle frame can handle the retrofit kit loads per EN 15194:

```matlab
motor_struct.type = 'hub';
motor_struct.position = 'rear';
motor_struct.mass_kg = 3.5;
motor_struct.max_torque_Nm = 40;

battery_struct.mass_kg = 2.8;
battery_struct.position = 'downtube';

bike_struct.frame_mass_kg = 2.5;
bike_struct.wheel_mass_kg_front = 1.2;
bike_struct.wheel_mass_kg_rear = 1.5;
bike_struct.rider_mass_kg = 75;
bike_struct.wheelbase_m = 1.05;
bike_struct.dropout_height_m = 0.05;

loads = ebike.structural_loads(motor_struct, battery_struct, bike_struct, dc, results);
```

### Checks performed:

- Reaction torque at dropout (hub) or BB shell (mid-drive)
- Fork/chainstay/seatstay bending moments
- Center of gravity shift with kit installed
- Weight distribution front/rear
- EN 15194 and EN ISO 4210 load compliance

---

## 16. Troubleshooting

### "No API key found"

**Cause:** Key hasn't been stored yet.  
**Fix:** Run `ebike.set_api_key('YOUR_KEY')` or enter it in the GUI.

### "Bicycling route unavailable, falling back to driving mode"

**Cause:** Google Maps has no cycling route between those locations.  
**Impact:** Minimal — the driving route is usually close enough. Elevation and distance are still accurate.

### Simulation errors about missing model

**Cause:** Simulink model not on path.  
**Fix:** Ensure the `models/` folder is on your MATLAB path. If installed via .mltbx, this is automatic.

### "Out of memory" during size_optimizer

**Cause:** Many combinations × long route = many simulations.  
**Fix:** Use a shorter drive cycle, or reduce the catalog sweep range.

### Thermal analysis shows unrealistic temperatures

**Cause:** Missing thermal parameters in inputs.  
**Fix:** Ensure these fields exist:
```matlab
inputs.motor_T_max_wind = 120;  % max winding temp (°C)
inputs.motor_T_tau = 300;       % thermal time constant (s)
```

### GUI map doesn't open

**Cause:** Firewall blocking localhost server or browser issue.  
**Fix:** Check that port 8765 is available. Try closing and reopening the app.

---

## 17. FAQ

**Q: Can I use this without a Google Maps API key?**  
A: You can skip `generate_drive_cycle` and manually create a drive cycle struct with `time`, `speed`, `slope`, `v_headwind`, `rho`, and `T_ambient_C` fields. The simulation and analysis functions work with any drive cycle, regardless of source.

**Q: How accurate is the battery model?**  
A: The 2RC Thevenin model captures the main dynamics (voltage sag under load, recovery during rest, Peukert losses at high C-rates). For detailed cell-level behavior, you would need cell-specific characterization data.

**Q: Can I add my own motors/batteries?**  
A: Yes. Either modify `ebike.component_catalog()` to add entries, or simply pass your own parameters directly in the `inputs` struct without using the catalog.

**Q: What's the difference between the GUI and scripting?**  
A: The GUI is best for single-route analysis with visual feedback. Scripting is better for parametric sweeps, automation, and integration with other tools.

**Q: Does this work on macOS/Linux?**  
A: Yes, as long as you have MATLAB R2023b+ with Simulink and the Optimization Toolbox.

**Q: Can I cite this toolkit?**  
A: Yes. Suggested citation:  
> Elfeky, A. (2026). E-Bike Design Toolkit: Route-aware e-bike drivetrain simulation and component sizing. Zewail City of Science and Technology. MATLAB File Exchange.

---

## Support

For questions, bug reports, or feature requests:  
**Email:** s-abdulrhman.elfeky@zewailcity.edu.eg

---

*Copyright 2026 Abdulrhman Elfeky. MIT License.*
