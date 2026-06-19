# E-Bike Design Toolkit

Route-aware e-bike drivetrain simulation and component sizing toolkit for MATLAB/Simulink.

## Features

- **Route-based drive cycle generation** — Google Maps route → elevation → weather → realistic speed profile
- **Simulink powertrain simulation** — Full physics model: motor, battery (2RC Thevenin), vehicle dynamics, rider
- **Component sizing optimizer** — Sweep motor/battery combinations against range/mass/cost targets
- **Thermal analysis** — Battery and motor temperature prediction with derating
- **Multi-scenario comparison** — Run multiple configurations and compare results
- **Interactive GUI** — Map-based route selection with live simulation

## Requirements

- MATLAB R2023b or later
- Simulink
- Optimization Toolbox

## Installation

### From .mltbx file
Double-click `EBikeDesignToolkit.mltbx` or run:
```matlab
matlab.addons.toolbox.installToolbox('EBikeDesignToolkit.mltbx')
```

### From source
```matlab
cd('path/to/E-Bike_Design_Matlab_Toolkit')
addpath(pwd)
```

## Quick Start

```matlab
% 1. Set your Google Maps API key (one-time setup)
ebike.set_api_key('YOUR_GOOGLE_MAPS_API_KEY')

% 2. Define bike parameters
inputs.max_speed_kmh = 25;
inputs.bike_mass_kg = 16;
inputs.rider_mass_kg = 75;
inputs.pedal_assist_level = 2;
inputs.regen_enabled = true;
inputs.motor_power_W = 500;
inputs.batt_capacity_Ah = 10;
inputs.batt_voltage_V = 36;

% 3. Generate drive cycle from a real route
dc = ebike.generate_drive_cycle('Zewail City', 'Cairo University', inputs);

% 4. Run simulation
results = ebike.run_simulation(dc, inputs);
fprintf('Range: %.1f km | Energy: %.0f Wh\n', results.range_km, results.E_used_Wh);

% 5. Thermal check
thermal = ebike.thermal_analysis(dc, results, inputs);
```

## API Key Setup

This toolkit uses:
- **Google Maps** (Directions + Places + Routes) — requires API key
- **Open-Topo-Data** (elevation) — free, no key needed
- **Open-Meteo** (weather) — free, no key needed

Get a Google Maps key at https://console.cloud.google.com/apis/credentials, then:
```matlab
ebike.set_api_key('AIzaSy...')
```

## Function Reference

| Function | Description |
|----------|-------------|
| `ebike.generate_drive_cycle` | Full route-to-drive-cycle pipeline |
| `ebike.run_simulation` | Run Simulink powertrain model |
| `ebike.thermal_analysis` | Battery & motor thermal analysis |
| `ebike.size_optimizer` | Find optimal motor+battery combo |
| `ebike.run_scenarios` | Multi-scenario comparison |
| `ebike.component_catalog` | Pre-loaded component specs |
| `ebike.drivetrain_config` | Gear/drivetrain analysis |
| `ebike.structural_loads` | Frame structural loads |
| `ebike.app` | Launch interactive GUI |

## Project Structure

```
E-Bike_Design_Matlab_Toolkit/
├── +ebike/              Namespace package (public API)
│   ├── +internal/       Internal helpers
│   ├── generate_drive_cycle.m
│   ├── run_simulation.m
│   └── ...
├── models/              Simulink model (EBikeModel.slx)
├── examples/            Demo scripts
├── doc/                 Documentation (GettingStarted.m)
├── tests/               Unit tests (matlab.unittest)
├── gui/                 App Designer GUI
├── src/                 Legacy source (backward compatible)
├── main.m               Legacy entry point
└── Contents.m           Toolbox version info
```

## Running Tests

```matlab
results = runtests('tests');
disp(results)
```

## Author

Abdulrhman Elfeky — Zewail City of Science and Technology, REE Department  
Graduation Project Phase 2, 2026

## Support

For questions, bug reports, or feature requests:  
**Email:** s-abdulrhman.elfeky@zewailcity.edu.eg

## License

MIT License. See [LICENSE](LICENSE).
