function weather = get_weather(lat, lon)
%GET_WEATHER Fetch current wind, temperature, and pressure from Open-Meteo.
%   weather = ebike.get_weather(lat, lon)
%
%   Inputs:
%     lat - latitude (degrees)
%     lon - longitude (degrees)
%
%   Output struct fields:
%     .wind_speed_ms       - wind speed (m/s)
%     .wind_dir_deg        - direction wind comes from (degrees)
%     .wind_dir_rad        - direction wind comes from (radians)
%     .temperature_C       - ambient temperature (C)
%     .air_density         - corrected air density (kg/m^3)
%     .surface_pressure_Pa - surface pressure (Pa)
%     .batt_derate         - battery capacity derating factor (0-1)
%
%   See also: ebike.generate_drive_cycle

    url = sprintf("https://api.open-meteo.com/v1/forecast?" + ...
          "latitude=%.4f&longitude=%.4f" + ...
          "&current=wind_speed_10m,wind_direction_10m,temperature_2m,surface_pressure", ...
          lat, lon);

    try
        r = webread(url, weboptions('Timeout', 10));
    catch ME
        warning('ebike:weatherApiFail', 'Weather API failed: %s. Using defaults.', ME.message);
        weather.wind_speed_ms = 0;
        weather.wind_dir_deg  = 0;
        weather.wind_dir_rad  = 0;
        weather.temperature_C = 25;
        weather.air_density   = 1.225;
        weather.surface_pressure_Pa = 101325;
        weather.batt_derate   = 1.0;
        return;
    end

    weather.wind_speed_ms = r.current.wind_speed_10m / 3.6;
    weather.wind_dir_deg  = r.current.wind_direction_10m;
    weather.wind_dir_rad  = deg2rad(r.current.wind_direction_10m);
    weather.temperature_C = r.current.temperature_2m;

    P = r.current.surface_pressure * 100;
    T_K = r.current.temperature_2m + 273.15;
    R_air = 287.05;
    weather.air_density        = P / (R_air * T_K);
    weather.surface_pressure_Pa = P;

    T = weather.temperature_C;
    if isnan(T), T = 25; end
    T_nodes = [-20,  -10,   0,  10,  20,  35,  45,  55,  65];
    d_nodes = [0.55, 0.65, 0.75, 0.88, 0.98, 1.0, 0.92, 0.80, 0.65];
    T_clamped = max(-20, min(65, T));
    weather.batt_derate = interp1(T_nodes, d_nodes, T_clamped, 'linear');
end
