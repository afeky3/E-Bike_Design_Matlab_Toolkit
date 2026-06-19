function struct_out = structural_loads(motor, battery, bike, dc, results)
%STRUCTURAL_LOADS  Frame force analysis for e-bike retrofit kit.
%
%   struct_out = ebike.structural_loads(motor, battery, bike, dc, results)
%
%   Computes:
%     - Reaction torque at dropout (hub motor) or BB shell (mid-drive)
%     - Fork load (front hub motor)
%     - Chainstay/seatstay bending moment (rear hub)
%     - Center of gravity shift with kit installed
%     - EN 15194 / EN ISO 4210 load checks
%     - Weight distribution front/rear
%
%   struct_out contains loads, CG position, EN check results, warnings.

    g = 9.81;

    % -- Component masses -----------------------------------------------------
    m_frame    = bike.frame_mass_kg;
    m_wheel_f  = bike.wheel_mass_kg_front;
    m_wheel_r  = bike.wheel_mass_kg_rear;
    m_rider    = bike.rider_mass_kg;
    m_motor    = motor.mass_kg;
    m_battery  = battery.mass_kg;

    % Motor position
    if strcmp(motor.type, 'hub') && strcmp(motor.position, 'rear')
        motor_x = bike.wheelbase_m;   % at rear axle
        motor_z = bike.dropout_height_m;
    elseif strcmp(motor.type, 'hub') && strcmp(motor.position, 'front')
        motor_x = 0;
        motor_z = bike.dropout_height_m;
    else  % mid-drive
        motor_x = bike.bb_x_m;       % BB position
        motor_z = bike.bb_height_m;
    end

    % Battery position (assumed on down tube / seat tube)
    batt_x = bike.battery_x_m;
    batt_z = bike.battery_z_m;

    % -- Center of gravity calculation ----------------------------------------
    % Reference: front axle = x=0, ground = z=0
    components = [
        m_frame,   bike.frame_cg_x,  bike.frame_cg_z;
        m_wheel_f, 0,                bike.wheel_radius_m;
        m_wheel_r, bike.wheelbase_m, bike.wheel_radius_m;
        m_rider,   bike.rider_cg_x,  bike.rider_cg_z;
        m_motor,   motor_x,          motor_z;
        m_battery, batt_x,           batt_z;
    ];

    m_total = sum(components(:,1));
    cg_x    = sum(components(:,1) .* components(:,2)) / m_total;
    cg_z    = sum(components(:,1) .* components(:,3)) / m_total;

    % Without kit (frame + wheels + rider only)
    comp_no_kit = components(1:4,:);
    m_no_kit    = sum(comp_no_kit(:,1));
    cg_x_no_kit = sum(comp_no_kit(:,1) .* comp_no_kit(:,2)) / m_no_kit;
    cg_z_no_kit = sum(comp_no_kit(:,1) .* comp_no_kit(:,3)) / m_no_kit;

    % -- Weight distribution --------------------------------------------------
    % Rear axle reaction: R_rear = m_total*g * cg_x / wheelbase
    R_rear    = m_total * g * cg_x    / bike.wheelbase_m;
    R_front   = m_total * g - R_rear;
    pct_rear  = R_rear  / (m_total*g) * 100;
    pct_front = R_front / (m_total*g) * 100;

    % -- Peak dynamic loads ---------------------------------------------------
    % Max acceleration from drive cycle
    dv = [diff(dc.speed); 0];
    a_max_accel = max(dv);   % m/s^2
    a_max_brake = -min(dv);  % m/s^2 (deceleration)

    % Dynamic load transfer during max acceleration
    % dR_rear = m * a * cg_z / wheelbase
    dR_accel = m_total * a_max_accel * cg_z / bike.wheelbase_m;
    dR_brake  = m_total * a_max_brake * cg_z / bike.wheelbase_m;

    R_rear_dynamic_max  = R_rear  + dR_accel;
    R_front_brake_max   = R_front + dR_brake;

    % -- Torque reactions -----------------------------------------------------
    % Hub motor: reaction torque at dropout = motor torque
    % Acts as a twisting force trying to rotate the dropout
    if strcmp(motor.type, 'hub')
        T_dropout_max = motor.max_torque_Nm;      % Nm at dropout
        F_dropout_tan = T_dropout_max / bike.wheel_radius_m;  % N tangential
        % Torque arm = axle nut spacing / 2 ~ 10mm typical
        torque_arm    = 0.010;  % m
        F_nut_clamp   = T_dropout_max / torque_arm;  % N clamping force needed

        % Chainstay/seatstay bending moment (rear hub)
        % Bending moment = T_dropout * lever_arm to frame joint
        lever_chain   = bike.chainstay_length_m;
        M_chainstay   = T_dropout_max * bike.wheel_radius_m / lever_chain;
    else
        T_dropout_max  = 0;
        F_dropout_tan  = 0;
        F_nut_clamp    = 0;
        M_chainstay    = 0;
    end

    % Mid-drive: BB shell reaction torque
    if strcmp(motor.type, 'mid-drive')
        T_bb_shell = motor.max_torque_Nm;   % Nm twisting BB shell
    else
        T_bb_shell = 0;
    end

    % -- EN 15194 / EN ISO 4210 checks ----------------------------------------
    % EN 15194:2017 -- EPAC (Electric Power Assisted Cycle) standard
    % Key limits:
    %   Max continuous motor power: 250W (EU) -- we flag if >250W
    %   Max assisted speed: 25 km/h (EU road legal)
    %   Motor must stop assisting above 25 km/h
    %   Max total vehicle mass: 30 kg recommended
    %   Braking: stop from 25 km/h within 7m dry / 11m wet

    en_checks = struct();

    % Power check
    if motor.power_W <= 250
        en_checks.power = struct('pass',true, 'value',motor.power_W, ...
            'limit',250,'note','EU road legal (<=250W)');
    else
        en_checks.power = struct('pass',false,'value',motor.power_W, ...
            'limit',250,'note','Exceeds EU 250W limit -- not road legal in EU');
    end

    % Speed check
    max_speed_kmh = max(dc.speed) * 3.6;
    if max_speed_kmh <= 25
        en_checks.speed = struct('pass',true,'value',max_speed_kmh, ...
            'limit',25,'note','Within 25 km/h EU assisted speed limit');
    else
        en_checks.speed = struct('pass',false,'value',max_speed_kmh, ...
            'limit',25,'note','Exceeds 25 km/h -- motor cutoff required');
    end

    % Mass check
    if m_total <= 30
        en_checks.mass = struct('pass',true,'value',m_total, ...
            'limit',30,'note','Within recommended 30 kg limit');
    else
        en_checks.mass = struct('pass',false,'value',m_total, ...
            'limit',30,'note','Exceeds 30 kg -- reduced maneuverability');
    end

    % Braking distance (simplified: v^2/2a, a=5.0 m/s^2 EN standard dry)
    v_test   = 25/3.6;  % m/s
    a_brake  = 5.0;     % m/s^2 EN 15194 minimum
    d_brake  = v_test^2 / (2*a_brake);
    if d_brake <= 7.0
        en_checks.braking = struct('pass',true,'value',d_brake, ...
            'limit',7.0,'note','Braking distance within 7m');
    else
        en_checks.braking = struct('pass',false,'value',d_brake, ...
            'limit',7.0,'note','May exceed 7m braking limit -- check brake spec');
    end

    % Dropout torque check vs standard QR axle strength
    % Standard QR can sustain ~50Nm before slipping in dropout
    if strcmp(motor.type,'hub')
        if T_dropout_max <= 50
            en_checks.dropout = struct('pass',true,'value',T_dropout_max, ...
                'limit',50,'note','Standard QR dropout sufficient');
        else
            en_checks.dropout = struct('pass',false,'value',T_dropout_max, ...
                'limit',50,'note','Torque arm adapter required -- QR will slip!');
        end
    end

    % -- Warnings -------------------------------------------------------------
    warnings = {};

    if pct_rear > 65
        warnings{end+1} = sprintf('Weight distribution: %.0f%% rear -- risk of front wheel lift on steep climbs', pct_rear);
    end
    if pct_front < 25
        warnings{end+1} = sprintf('Front wheel: only %.0f%% load -- reduced steering traction', pct_front);
    end
    if ~en_checks.power.pass
        warnings{end+1} = sprintf('EN 15194: Motor %.0fW exceeds 250W EU legal limit', motor.power_W);
    end
    if strcmp(motor.type,'hub') && T_dropout_max > 50
        warnings{end+1} = 'Install torque arm -- dropout torque exceeds quick-release limit!';
    end
    if m_total > 35
        warnings{end+1} = sprintf('Total mass %.1f kg is high -- check frame rating', m_total);
    end
    if abs(cg_x - cg_x_no_kit) > 0.05
        warnings{end+1} = sprintf('CG shifted %.0f mm fore/aft -- handling will change', ...
            abs(cg_x - cg_x_no_kit)*1000);
    end
    if abs(cg_z - cg_z_no_kit) > 0.05
        warnings{end+1} = sprintf('CG raised %.0f mm -- reduced stability', ...
            abs(cg_z - cg_z_no_kit)*1000);
    end

    % -- Pack output ----------------------------------------------------------
    struct_out.cg_x           = cg_x;
    struct_out.cg_z           = cg_z;
    struct_out.cg_x_no_kit    = cg_x_no_kit;
    struct_out.cg_z_no_kit    = cg_z_no_kit;
    struct_out.pct_front      = pct_front;
    struct_out.pct_rear       = pct_rear;
    struct_out.R_rear_static  = R_rear;
    struct_out.R_front_static = R_front;
    struct_out.R_rear_dynamic = R_rear_dynamic_max;
    struct_out.R_front_dynamic= R_front_brake_max;
    struct_out.T_dropout      = T_dropout_max;
    struct_out.F_dropout_tan  = F_dropout_tan;
    struct_out.F_nut_clamp    = F_nut_clamp;
    struct_out.M_chainstay    = M_chainstay;
    struct_out.T_bb_shell     = T_bb_shell;
    struct_out.m_total        = m_total;
    struct_out.en_checks      = en_checks;
    struct_out.warnings       = warnings;

    % -- Print ----------------------------------------------------------------
    fprintf('\n=== STRUCTURAL LOAD ANALYSIS ===\n');
    fprintf('Total mass:        %.1f kg\n', m_total);
    fprintf('CG position:       x=%.2fm, z=%.2fm  ', cg_x, cg_z);
    fprintf('(shift: dx=%.0fmm, dz=%.0fmm)\n', ...
        (cg_x-cg_x_no_kit)*1000, (cg_z-cg_z_no_kit)*1000);
    fprintf('Weight dist:       Front %.0f%%  |  Rear %.0f%%\n', pct_front, pct_rear);
    fprintf('Peak rear load:    %.0f N (static) -> %.0f N (dynamic accel)\n', ...
        R_rear, R_rear_dynamic_max);
    if strcmp(motor.type,'hub')
        fprintf('Dropout torque:    %.0f Nm  ->  Clamp force needed: %.0f N\n', ...
            T_dropout_max, F_nut_clamp);
    else
        fprintf('BB shell torque:   %.0f Nm\n', T_bb_shell);
    end

    fprintf('\nEN 15194 Compliance:\n');
    fns = fieldnames(en_checks);
    for i = 1:length(fns)
        c = en_checks.(fns{i});
        sym = 'FAIL'; if c.pass, sym = 'PASS'; end
        fprintf('  [%s] %-12s %.1f / %.0f -- %s\n', sym, fns{i}, c.value, c.limit, c.note);
    end

    fprintf('\nWarnings:\n');
    if isempty(warnings)
        fprintf('  No structural warnings\n');
    else
        for i = 1:length(warnings)
            fprintf('  %s\n', warnings{i});
        end
    end

    % -- Plot -----------------------------------------------------------------
    plot_structural(struct_out, bike, motor);
end

function plot_structural(s, bike, motor)
    fig = figure('Name','Structural Load Analysis','NumberTitle','off', ...
        'Position',[130 60 1050 640],'Color',[0.97 0.97 0.98]);

    % 1. CG position diagram
    ax1 = subplot(2,2,1); hold(ax1,'on');
    % Bike outline (simplified)
    rectangle(ax1,'Position',[0 0 bike.wheelbase_m 0.02], ...
        'FaceColor',[0.7 0.7 0.7]);
    % Wheels
    theta = linspace(0,2*pi,50);
    r = bike.wheel_radius_m;
    plot(ax1, r*cos(theta), r + r*sin(theta),'b-','LineWidth',2);
    plot(ax1, bike.wheelbase_m + r*cos(theta), r + r*sin(theta),'b-','LineWidth',2);
    % CG markers
    plot(ax1, s.cg_x_no_kit, s.cg_z_no_kit,'ko','MarkerSize',10,'LineWidth',2,'DisplayName','CG (no kit)');
    plot(ax1, s.cg_x,        s.cg_z,        'r*','MarkerSize',14,'LineWidth',2,'DisplayName','CG (with kit)');
    arrow_dx = s.cg_x - s.cg_x_no_kit;
    arrow_dz = s.cg_z - s.cg_z_no_kit;
    if abs(arrow_dx)+abs(arrow_dz) > 0.001
        quiver(ax1, s.cg_x_no_kit, s.cg_z_no_kit, arrow_dx, arrow_dz, ...
            0,'Color','m','LineWidth',1.5,'MaxHeadSize',0.5);
    end
    legend(ax1,'Location','northwest','FontSize',8);
    xlabel(ax1,'x (m)'); ylabel(ax1,'z (m)');
    title(ax1,'Center of Gravity Shift','FontWeight','bold');
    axis(ax1,'equal'); grid(ax1,'on');

    % 2. Weight distribution
    ax2 = subplot(2,2,2);
    bar(ax2,[s.pct_front, s.pct_rear],'FaceColor','flat', ...
        'CData',[0.2 0.5 0.8; 0.85 0.33 0]);
    set(ax2,'XTickLabel',{'Front axle','Rear axle'});
    ylabel(ax2,'Weight distribution (%)');
    title(ax2,'Static Weight Distribution','FontWeight','bold');
    yline(ax2,40,'--k','Label','40% ideal','FontSize',8);
    yline(ax2,60,'--k','Label','60% ideal','FontSize',8);
    ylim(ax2,[0 100]); grid(ax2,'on');
    text(ax2,1,s.pct_front+2,sprintf('%.0f%%',s.pct_front), ...
        'HorizontalAlignment','center','FontWeight','bold','FontSize',11);
    text(ax2,2,s.pct_rear+2,sprintf('%.0f%%',s.pct_rear), ...
        'HorizontalAlignment','center','FontWeight','bold','FontSize',11);

    % 3. EN 15194 compliance
    ax3 = subplot(2,2,3);
    fns = fieldnames(s.en_checks);
    n_checks = length(fns);
    colors_en = zeros(n_checks,3);
    pct_vals  = zeros(n_checks,1);
    labels_en = cell(n_checks,1);
    for i = 1:n_checks
        c = s.en_checks.(fns{i});
        pct_vals(i)  = min(c.value / c.limit * 100, 150);
        labels_en{i} = fns{i};
        if c.pass
            colors_en(i,:) = [0.13 0.55 0.13];
        else
            colors_en(i,:) = [0.78 0.08 0.08];
        end
    end
    b = bar(ax3, pct_vals,'FaceColor','flat','CData',colors_en);
    yline(ax3,100,'--r','LineWidth',1.5,'Label','Limit (100%)');
    set(ax3,'XTickLabel',labels_en,'XTickLabelRotation',20,'FontSize',9);
    ylabel(ax3,'% of limit'); title(ax3,'EN 15194 Compliance','FontWeight','bold');
    ylim(ax3,[0 160]); grid(ax3,'on');

    % 4. Dynamic loads
    ax4 = subplot(2,2,4);
    loads = [s.R_front_static, s.R_rear_static; ...
             s.R_front_dynamic, s.R_rear_dynamic];
    bar(ax4, loads, 'grouped');
    set(ax4,'XTickLabel',{'Static','Dynamic (braking)'},'FontSize',10);
    legend(ax4,{'Front axle','Rear axle'},'Location','northwest','FontSize',9);
    ylabel(ax4,'Axle load (N)');
    title(ax4,'Static vs Dynamic Axle Loads','FontWeight','bold');
    grid(ax4,'on');

    sgtitle(fig,sprintf('Structural Analysis -- %s %dW | Total %.1f kg', ...
        motor.type, motor.power_W, s.m_total), ...
        'FontSize',12,'FontWeight','bold');
    drawnow;
end
