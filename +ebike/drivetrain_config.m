function dt_out = drivetrain_config(motor, bike, rider)
%DRIVETRAIN_CONFIG  Mid-drive and hub-drive configurator with gear analysis.
%
%   dt_out = ebike.drivetrain_config(motor, bike, rider)
%
%   motor struct:
%     .type           - 'hub' | 'mid-drive'
%     .power_W        - rated power
%     .voltage_V
%     .max_torque_Nm  - at motor shaft (mid-drive) or wheel (hub)
%     .omega_base     - base speed rad/s
%     .Kt             - torque constant
%
%   bike struct:
%     .wheel_radius_m   - 0.34 for 28"
%     .crank_length_m   - 0.175 typical
%     .chainring_teeth  - e.g. 42
%     .cassette_teeth   - array e.g. [11,13,15,18,21,25,30,34]
%     .total_mass_kg    - bike + motor + battery
%
%   rider struct:
%     .mass_kg
%     .P_max_W         - max sustained power
%     .cadence_opt     - optimal cadence RPM

    fprintf('\n======================================\n');
    fprintf(  '     DRIVETRAIN CONFIGURATOR           \n');
    fprintf(  '======================================\n');
    fprintf('Motor type: %s  |  Power: %dW  |  Voltage: %dV\n\n', ...
        motor.type, motor.power_W, motor.voltage_V);

    n_gears = length(bike.cassette_teeth);
    Rw      = bike.wheel_radius_m;

    % -- Gear ratios ----------------------------------------------------------
    gear_ratios = bike.chainring_teeth ./ bike.cassette_teeth;

    % -- Speed range per gear -------------------------------------------------
    % v = omega_crank * gear_ratio * Rw
    % omega_crank (rad/s) from cadence RPM
    cadence_range = linspace(40, 120, 200);  % RPM
    omega_crank   = cadence_range * 2*pi/60;

    % Bike speed per gear
    v_gear = zeros(n_gears, length(cadence_range));
    for g = 1:n_gears
        omega_wheel = omega_crank * gear_ratios(g);
        v_gear(g,:) = omega_wheel * Rw * 3.6;  % km/h
    end

    % -- Motor torque at wheel per gear ---------------------------------------
    % Chain/derailleur efficiency: ~97% per stage, ~95% total for derailleur system
    eta_chain = 0.95;
    if strcmp(motor.type, 'mid-drive')
        % Motor torque amplified through chainring/sprocket then cassette
        T_wheel_per_gear = motor.max_torque_Nm * gear_ratios * eta_chain;
    else
        % Hub motor: T at wheel directly (no chain losses)
        T_wheel_per_gear = motor.max_torque_Nm * ones(1, n_gears);
        eta_chain = 1.0;
    end

    % -- Power at wheel per gear ----------------------------------------------
    % P_wheel = T_wheel * omega_wheel
    P_wheel_gear = zeros(n_gears, length(cadence_range));
    for g = 1:n_gears
        omega_w = omega_crank * gear_ratios(g);
        % Motor power limited by rated power
        P_avail = min(motor.power_W, T_wheel_per_gear(g) * omega_w);
        P_wheel_gear(g,:) = max(0, P_avail);
    end

    % -- Optimal gear selection -----------------------------------------------
    % For each speed, find gear that operates motor closest to peak efficiency
    v_range    = linspace(2, max(motor.max_torque_Nm * Rw * gear_ratios(1)) * 3.6 * 0.8, 100);
    best_gear  = zeros(size(v_range));
    best_eff   = zeros(size(v_range));

    for vi = 1:length(v_range)
        v_ms = v_range(vi) / 3.6;
        best_e = 0;
        best_g = 1;
        for g = 1:n_gears
            % Cadence at this speed in this gear
            omega_w = v_ms / Rw;
            omega_c = omega_w / gear_ratios(g);
            cad     = omega_c * 60 / (2*pi);
            if cad < 40 || cad > 120, continue; end
            % Motor operates at omega_motor = omega_wheel (hub) or via chain (mid)
            if strcmp(motor.type, 'mid-drive')
                omega_m = omega_c * (bike.chainring_teeth / mean(bike.cassette_teeth));
            else
                omega_m = omega_w;
            end
            % Simple efficiency estimate: peak at omega_base
            e = exp(-0.5*((omega_m - motor.omega_base)/motor.omega_base*2)^2);
            if e > best_e
                best_e = e; best_g = g;
            end
        end
        best_gear(vi) = best_g;
        best_eff(vi)  = best_e;
    end

    % -- Force at wheel vs speed ----------------------------------------------
    F_motor_wheel = zeros(n_gears, 1);
    for g = 1:n_gears
        F_motor_wheel(g) = T_wheel_per_gear(g) / Rw;
    end

    % -- Print gear table -----------------------------------------------------
    fprintf('%-6s %-10s %-14s %-14s %-14s\n', ...
        'Gear', 'Ratio', 'T_wheel(Nm)', 'F_wheel(N)', 'v@90RPM(km/h)');
    fprintf('%s\n', repmat('-',60,1));
    for g = 1:n_gears
        v_at90 = 90*2*pi/60 * gear_ratios(g) * Rw * 3.6;
        fprintf('  %2d   %5.2f      %8.1f       %8.1f       %8.1f\n', ...
            g, gear_ratios(g), T_wheel_per_gear(g), F_motor_wheel(g), v_at90);
    end

    % -- Pack output ----------------------------------------------------------
    dt_out.gear_ratios      = gear_ratios;
    dt_out.v_gear_kmh       = v_gear;
    dt_out.T_wheel_gear     = T_wheel_per_gear;
    dt_out.F_wheel_gear     = F_motor_wheel;
    dt_out.P_wheel_gear     = P_wheel_gear;
    dt_out.cadence_range    = cadence_range;
    dt_out.best_gear        = best_gear;
    dt_out.v_range_kmh      = v_range;
    dt_out.motor_type       = motor.type;
    dt_out.n_gears          = n_gears;

    % -- Plot -----------------------------------------------------------------
    plot_drivetrain(dt_out, bike, motor);
end

function plot_drivetrain(dt, bike, motor)
    fig = figure('Name','Drivetrain Configuration','NumberTitle','off', ...
        'Position',[130 60 1050 650],'Color',[0.97 0.97 0.98]);
    colors = parula(dt.n_gears);
    gear_labels = compose('Gear %d (%d/%d)', (1:dt.n_gears)', ...
        bike.chainring_teeth*ones(dt.n_gears,1), bike.cassette_teeth(:));

    % 1. Speed vs Cadence per gear
    ax1 = subplot(2,2,1); hold(ax1,'on');
    for g = 1:dt.n_gears
        plot(ax1, dt.cadence_range, dt.v_gear_kmh(g,:), ...
            'Color',colors(g,:),'LineWidth',1.5);
    end
    xline(ax1,70,'--k','LineWidth',1,'Label','Min 70 RPM');
    xline(ax1,100,'--k','LineWidth',1,'Label','Opt 100 RPM');
    xlabel(ax1,'Cadence (RPM)'); ylabel(ax1,'Speed (km/h)');
    title(ax1,'Speed vs Cadence per Gear','FontWeight','bold');
    legend(ax1,gear_labels,'Location','northwest','FontSize',7);
    grid(ax1,'on');

    % 2. Torque at wheel per gear
    ax2 = subplot(2,2,2);
    bar(ax2, dt.T_wheel_gear, 'FaceColor','flat', ...
        'CData', repmat([0.2 0.4 0.8],dt.n_gears,1));
    set(ax2,'XTickLabel',gear_labels,'XTickLabelRotation',30,'FontSize',8);
    ylabel(ax2,'Torque at wheel (Nm)');
    title(ax2, sprintf('Wheel Torque per Gear (%s)', motor.type),'FontWeight','bold');
    grid(ax2,'on');

    % 3. Power envelope
    ax3 = subplot(2,2,3); hold(ax3,'on');
    for g = 1:dt.n_gears
        plot(ax3, dt.v_gear_kmh(g,:), dt.P_wheel_gear(g,:), ...
            'Color',colors(g,:),'LineWidth',1.5);
    end
    yline(ax3, motor.power_W,'--r','LineWidth',1.5,'Label',sprintf(' %.0fW rated',motor.power_W));
    xlabel(ax3,'Speed (km/h)'); ylabel(ax3,'Power (W)');
    title(ax3,'Power Envelope','FontWeight','bold');
    legend(ax3,gear_labels,'Location','northwest','FontSize',7);
    grid(ax3,'on');

    % 4. Optimal gear selection
    ax4 = subplot(2,2,4);
    stairs(ax4, dt.v_range_kmh, dt.best_gear, 'Color',[0.13 0.55 0.13],'LineWidth',2);
    set(ax4,'YTick',1:dt.n_gears,'YTickLabel',gear_labels,'FontSize',8);
    xlabel(ax4,'Speed (km/h)'); ylabel(ax4,'Recommended Gear');
    title(ax4,'Optimal Gear for Motor Efficiency','FontWeight','bold');
    ylim(ax4,[0.5 dt.n_gears+0.5]); grid(ax4,'on');

    sgtitle(fig,sprintf('Drivetrain Analysis -- %s | %dW | %s', ...
        motor.type, motor.power_W, ...
        sprintf('%d/%d', bike.chainring_teeth, bike.cassette_teeth(1))), ...
        'FontSize',12,'FontWeight','bold');
    drawnow;
end
