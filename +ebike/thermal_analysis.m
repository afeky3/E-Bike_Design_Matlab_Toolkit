function thermal = thermal_analysis(dc, results, inputs)
%THERMAL_ANALYSIS  Battery and motor thermal analysis over a drive cycle.
%
%   thermal = ebike.thermal_analysis(dc, results, inputs)
%
%   Computes:
%     - Battery core temperature vs time (lumped thermal model)
%     - Motor winding temperature vs time
%     - Thermal warnings (overheating risk)
%     - Cooling requirement estimate
%
%   Returns thermal struct with temperature arrays and warnings.

    dt        = 1;  % timestep s
    N         = length(results.time);
    T_amb     = dc.T_ambient_C;

    % -- BATTERY THERMAL MODEL -----------------------------------------------
    % Lumped model: m_batt * Cp * dT/dt = Q_gen - Q_dissipated
    % Q_gen = I^2*R0 + RC losses (from simulation)
    % Q_diss = (T_cell - T_amb) / R_th_batt

    % Battery thermal parameters
    batt_Wh    = inputs.batt_capacity_Ah * inputs.batt_voltage_V;
    m_batt     = inputs.batt_capacity_Ah * 0.065;    % ~65g per Wh (typical Li-ion pack)
    Cp_batt    = 1050;    % J/(kg*K) -- specific heat of Li-ion cell
    R_th_batt  = 4.0;     % deg C/W -- thermal resistance pack->ambient (passive cooling)
    T_batt_max = 45;      % deg C -- safe operating limit
    T_batt_crit= 60;      % deg C -- damage threshold

    T_batt    = zeros(N,1);
    T_batt(1) = T_amb;

    for k = 2:N
        Q_gen  = results.Q_heat(k-1);                             % W from 2RC model
        Q_diss = (T_batt(k-1) - T_amb) / R_th_batt;
        dT     = (Q_gen - Q_diss) * dt / (m_batt * Cp_batt);
        T_batt(k) = T_batt(k-1) + dT;
    end

    % Capacity derating from temperature -- smooth interpolation
    T_nodes = [-20, -10, 0, 10, 20, 35, 45, 55, 65];
    d_nodes = [0.55, 0.65, 0.75, 0.88, 0.98, 1.0, 0.92, 0.80, 0.65];
    T_clamped = max(-20, min(65, T_batt));
    derate_curve = interp1(T_nodes, d_nodes, T_clamped, 'linear');

    % -- MOTOR THERMAL MODEL -------------------------------------------------
    % Simple first-order: dT_w/dt = (P_loss/R_th_mot - (T_w-T_amb)) / tau_th
    T_wind_max = inputs.motor_T_max_wind;
    R_th_mot   = 0.10;    % deg C/W -- thermal resistance winding->case
    tau_mot    = inputs.motor_T_tau;   % thermal time constant s

    T_motor   = zeros(N,1);
    T_motor(1)= T_amb;

    for k = 2:N
        P_loss = max(0, abs(results.P_batt(k-1)) - abs(results.P_motor(k-1)));
        T_ss   = T_amb + P_loss * R_th_mot;
        dT     = dt * (T_ss - T_motor(k-1)) / tau_mot;
        T_motor(k) = T_motor(k-1) + dT;
    end

    % -- WARNINGS -------------------------------------------------------------
    warnings = {};

    if max(T_batt) > T_batt_crit
        warnings{end+1} = sprintf('CRITICAL: Battery reached %.0f deg C (limit %.0f deg C) -- damage risk!', ...
            max(T_batt), T_batt_crit);
    elseif max(T_batt) > T_batt_max
        t_over = results.time(find(T_batt > T_batt_max, 1));
        warnings{end+1} = sprintf('WARNING: Battery exceeded %.0f deg C after %.0f min -- reduced capacity', ...
            T_batt_max, t_over/60);
    end

    if max(T_motor) > T_wind_max * 0.9
        warnings{end+1} = sprintf('WARNING: Motor winding at %.0f deg C (limit %.0f deg C) -- thermal derating active', ...
            max(T_motor), T_wind_max);
    end

    if max(T_batt) < T_amb + 5
        warnings{end+1} = 'Battery temperature well within safe range';
    end

    if max(T_motor) < T_wind_max * 0.7
        warnings{end+1} = 'Motor temperature well within safe range';
    end

    % -- COOLING REQUIREMENT --------------------------------------------------
    % If peak battery temp exceeds T_batt_max, estimate cooling power needed
    if max(T_batt) > T_batt_max
        Q_excess    = (max(T_batt) - T_batt_max) / R_th_batt;
        cooling_req = sprintf('Active cooling required: >=%.0f W cooling capacity', Q_excess);
    else
        cooling_req = 'Passive cooling sufficient for this route';
    end

    % -- PACK OUTPUT ----------------------------------------------------------
    thermal.T_battery       = T_batt;
    thermal.T_motor         = T_motor;
    thermal.T_ambient       = T_amb;
    thermal.derate_curve    = derate_curve;
    thermal.T_batt_max      = max(T_batt);
    thermal.T_motor_max     = max(T_motor);
    thermal.T_batt_limit    = T_batt_max;
    thermal.T_motor_limit   = T_wind_max;
    thermal.warnings        = warnings;
    thermal.cooling_req     = cooling_req;
    thermal.avg_derate      = mean(derate_curve);
    thermal.time            = results.time;

    % Print warnings
    fprintf('\n=== THERMAL ANALYSIS ===\n');
    fprintf('Battery peak temp:  %.1f deg C  (limit %.0f deg C)\n', thermal.T_batt_max, T_batt_max);
    fprintf('Motor peak temp:    %.1f deg C  (limit %.0f deg C)\n', thermal.T_motor_max, T_wind_max);
    fprintf('Avg capacity derate: %.0f%%\n', thermal.avg_derate*100);
    fprintf('Cooling: %s\n', cooling_req);
    fprintf('\nWarnings:\n');
    for i = 1:length(warnings)
        fprintf('  %s\n', warnings{i});
    end

    % -- Plot -----------------------------------------------------------------
    plot_thermal(thermal, dc);
end

function plot_thermal(th, dc)
    t = th.time / 60;
    fig = figure('Name','Thermal Analysis','NumberTitle','off', ...
        'Position',[130 60 1000 620],'Color',[0.97 0.97 0.98]);

    % 1. Battery temperature
    ax1 = subplot(2,2,1); hold(ax1,'on');
    fill(ax1,[t;flipud(t)], ...
        [th.T_battery; th.T_ambient*ones(size(th.T_battery))], ...
        [1 0.9 0.8],'EdgeColor','none','FaceAlpha',0.5);
    plot(ax1,t,th.T_battery,'Color',[0.85 0.33 0],'LineWidth',2,'DisplayName','Battery');
    yline(ax1,th.T_batt_limit,'--r','LineWidth',1.5,'Label',sprintf(' Safe limit %.0f deg C',th.T_batt_limit));
    yline(ax1,th.T_ambient,'--','Color',[0.5 0.5 0.5],'LineWidth',1,'Label',sprintf(' Ambient %.0f deg C',th.T_ambient));
    xlabel(ax1,'Time (min)'); ylabel(ax1,'Temperature (deg C)');
    title(ax1,'Battery Core Temperature','FontWeight','bold');
    grid(ax1,'on');

    % 2. Motor temperature
    ax2 = subplot(2,2,2); hold(ax2,'on');
    fill(ax2,[t;flipud(t)], ...
        [th.T_motor; th.T_ambient*ones(size(th.T_motor))], ...
        [0.9 0.85 0.97],'EdgeColor','none','FaceAlpha',0.5);
    plot(ax2,t,th.T_motor,'Color',[0.45 0.18 0.69],'LineWidth',2,'DisplayName','Motor');
    yline(ax2,th.T_motor_limit,'--r','LineWidth',1.5,'Label',sprintf(' Max winding %.0f deg C',th.T_motor_limit));
    yline(ax2,th.T_ambient,'--','Color',[0.5 0.5 0.5],'LineWidth',1);
    xlabel(ax2,'Time (min)'); ylabel(ax2,'Temperature (deg C)');
    title(ax2,'Motor Winding Temperature','FontWeight','bold');
    grid(ax2,'on');

    % 3. Capacity derating
    ax3 = subplot(2,2,3);
    plot(ax3,t,th.derate_curve*100,'Color',[0.13 0.55 0.13],'LineWidth',1.8);
    yline(ax3,100,'--','Color',[0.5 0.5 0.5],'LineWidth',1,'Label','100% capacity');
    xlabel(ax3,'Time (min)'); ylabel(ax3,'Available capacity (%)');
    title(ax3,'Thermal Capacity Derating','FontWeight','bold');
    ylim(ax3,[50 105]); grid(ax3,'on');

    % 4. Temperature vs elevation
    ax4 = subplot(2,2,4); hold(ax4,'on');
    if isfield(dc,'elevation') && ~isempty(dc.elevation)
        d_km = [0;cumsum(sqrt(sum(diff(dc.coords*pi/180*6371000).^2,2)))]/1000;
        T_interp = interp1(t, th.T_battery, ...
            linspace(t(1),t(end),length(d_km)), 'linear');
        scatter(ax4, d_km, dc.elevation, 20, T_interp, 'filled');
        cb = colorbar(ax4);
        cb.Label.String = 'Battery Temp (deg C)';
        xlabel(ax4,'Distance (km)'); ylabel(ax4,'Elevation (m)');
        title(ax4,'Battery Temp Along Route','FontWeight','bold');
    end
    grid(ax4,'on');

    % Warning text
    warn_str = strjoin(th.warnings, newline);
    annotation(fig,'textbox',[0 0 1 0.04],'String',warn_str, ...
        'FontSize',9,'Color',[0.6 0.1 0.1], ...
        'BackgroundColor',[1 0.97 0.87],'EdgeColor',[0.9 0.7 0.3], ...
        'HorizontalAlignment','center','VerticalAlignment','middle', ...
        'FitBoxToText','off');

    sgtitle(fig,'Thermal Analysis','FontSize',12,'FontWeight','bold');
    drawnow;
end
