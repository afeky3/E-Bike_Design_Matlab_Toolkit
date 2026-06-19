function [best, grid_results] = size_optimizer(target, base_inputs, dc)
%SIZE_OPTIMIZER  Find optimal motor + battery combination for design targets.
%
%   [best, grid_results] = size_optimizer(target, base_inputs, dc)
%
%   target struct fields:
%     .range_km      - minimum required range
%     .max_mass_kg   - maximum added kit mass (motor + battery)
%     .max_price_USD - maximum kit cost
%     .priority      - 'range' | 'efficiency' | 'cost' | 'balanced'
%
%   base_inputs: bike_inputs with rider/bike mass, Cd, Cr etc.
%   dc: pre-generated drive cycle (avoids API calls in the sweep)
%
%   Returns:
%     best         - struct with optimal motor + battery + metrics
%     grid_results - table of all valid combinations

    this_dir = fileparts(mfilename('fullpath'));
    addpath(fullfile(this_dir,'..','simulation'));
    addpath(fullfile(this_dir,'..','catalog'));

    cat = component_catalog();
    motors    = cat.motors;
    batteries = cat.batteries;

    % Sweep grids
    motor_powers  = [250, 500, 750, 1000];   % W
    motor_voltages= [36,  48,  72];
    batt_Ah       = [7.8, 10,  13,  15,  20];

    fprintf('\n╔══════════════════════════════════════╗\n');
    fprintf(  '║      COMPONENT SIZING OPTIMIZER      ║\n');
    fprintf(  '╚══════════════════════════════════════╝\n');
    fprintf('Target: range≥%.0fkm | mass≤%.1fkg | price≤$%.0f | priority=%s\n\n', ...
        target.range_km, target.max_mass_kg, target.max_price_USD, target.priority);

    results = {};
    row = 0;

    for mi = 1:length(motors)
        m = motors(mi);
        for bi = 1:length(batteries)
            b = batteries(bi);

            % Voltage compatibility check
            if abs(m.voltage_V - b.voltage_V) > 12
                continue;
            end

            % Mass check
            kit_mass = m.mass_kg + b.mass_kg;
            if kit_mass > target.max_mass_kg
                continue;
            end

            % Price check
            kit_price = m.price_USD + b.price_USD;
            if kit_price > target.max_price_USD
                continue;
            end

            % Build inputs for this combination
            inp = base_inputs;
            inp.motor_power_W    = m.power_W;
            inp.motor_voltage_V  = m.voltage_V;
            inp.motor_max_torque = m.max_torque_Nm;
            inp.motor_peak_eff   = m.peak_eff;
            inp.motor_omega_base = m.omega_base;
            inp.motor_Kt         = m.Kt;
            inp.motor_R_phase    = m.R_phase;
            inp.motor_k_iron     = m.k_iron;
            inp.batt_capacity_Ah = b.Ah;
            inp.batt_voltage_V   = b.voltage_V;
            inp.batt_R_int       = b.R0;
            inp.batt_R1          = b.R1;
            inp.batt_C1          = b.C1;
            inp.batt_R2          = b.R2;
            inp.batt_C2          = b.C2;
            inp.peukert_n        = b.peukert_n;
            inp.batt_n_series    = b.n_series;
            inp.batt_n_parallel  = b.n_parallel;
            if strcmp(m.type, 'mid-drive')
                inp.gear_ratio = m.gear_ratio;
            else
                inp.gear_ratio = 1.0;
            end

            try
                res = run_simulation(dc, inp);

                % Filter by range
                if res.range_km < target.range_km
                    continue;
                end

                row = row + 1;
                results{row} = struct( ...
                    'motor_name',    m.name, ...
                    'battery_name',  b.name, ...
                    'motor_type',    m.type, ...
                    'kit_mass_kg',   kit_mass, ...
                    'kit_price_USD', kit_price, ...
                    'range_km',      res.range_km, ...
                    'SoC_end',       res.SoC_final, ...
                    'energy_Wh',     res.E_used_Wh, ...
                    'wh_per_km',     res.E_used_Wh/max(dc.total_distance_km,0.1), ...
                    'motor_eff',     res.avg_motor_eff, ...
                    'peak_W',        max(res.P_motor), ...
                    'batt_Wh',       b.Ah * b.voltage_V, ...
                    'range_per_kg',  res.range_km / kit_mass, ...
                    'range_per_usd', res.range_km / max(kit_price,1) ...
                );

                fprintf('  [%2d] %-30s + %-25s → %.1f km, $%d, %.1f kg\n', ...
                    row, m.name(1:min(30,end)), b.name(1:min(25,end)), ...
                    res.range_km, kit_price, kit_mass);
            catch ME
                fprintf('  [SKIP] %s + %s — %s\n', ...
                    m.name(1:min(20,end)), b.name(1:min(20,end)), ME.message);
            end
        end
    end

    if isempty(results)
        fprintf('\nNo combinations meet the targets. Try relaxing constraints.\n');
        best = []; grid_results = [];
        return;
    end

    % ── Convert to table ──────────────────────────────────────────────
    motor_names  = cellfun(@(r) string(r.motor_name),    results, 'UniformOutput',false);
    batt_names   = cellfun(@(r) string(r.battery_name),  results, 'UniformOutput',false);
    motor_types  = cellfun(@(r) string(r.motor_type),    results, 'UniformOutput',false);
    kit_mass     = cellfun(@(r) r.kit_mass_kg,    results);
    kit_price    = cellfun(@(r) r.kit_price_USD,  results);
    range_v      = cellfun(@(r) r.range_km,       results);
    wh_km        = cellfun(@(r) r.wh_per_km,      results);
    eff_v        = cellfun(@(r) r.motor_eff*100,  results);
    r_per_kg     = cellfun(@(r) r.range_per_kg,   results);
    r_per_usd    = cellfun(@(r) r.range_per_usd,  results);
    batt_wh      = cellfun(@(r) r.batt_Wh,        results);

    grid_results = table( ...
        vertcat(motor_names{:}), vertcat(batt_names{:}), vertcat(motor_types{:}), ...
        kit_mass(:), kit_price(:), range_v(:), wh_km(:), eff_v(:), ...
        batt_wh(:), r_per_kg(:), r_per_usd(:), ...
        'VariableNames', {'Motor','Battery','Type', ...
        'Mass_kg','Price_USD','Range_km','Wh_per_km','Eff_pct', ...
        'Batt_Wh','Range_per_kg','Range_per_USD'});

    % ── Score and rank ────────────────────────────────────────────────
    switch target.priority
        case 'range'
            scores = range_v / max(range_v);
        case 'efficiency'
            scores = (1./wh_km) / max(1./wh_km);
        case 'cost'
            scores = (1./kit_price) / max(1./kit_price);
        case 'balanced'
            scores = 0.35*(range_v/max(range_v)) + ...
                     0.25*(1./wh_km/max(1./wh_km)) + ...
                     0.25*(1./kit_price/max(1./kit_price)) + ...
                     0.15*(1./kit_mass/max(1./kit_mass));
        otherwise
            scores = range_v / max(range_v);
    end

    [~, best_idx] = max(scores);
    best = results{best_idx};
    best.score = scores(best_idx);

    % ── Print best ────────────────────────────────────────────────────
    fprintf('\n╔══════════════════════════════════════╗\n');
    fprintf(  '║           OPTIMAL COMBINATION         ║\n');
    fprintf(  '╠══════════════════════════════════════╣\n');
    fprintf('║ Motor:   %-28s║\n', best.motor_name(1:min(28,end)));
    fprintf('║ Battery: %-28s║\n', best.battery_name(1:min(28,end)));
    fprintf('╠══════════════════════════════════════╣\n');
    fprintf('║ Range:       %6.1f km                ║\n', best.range_km);
    fprintf('║ Kit mass:    %6.1f kg                ║\n', best.kit_mass_kg);
    fprintf('║ Kit price:   $%6.0f                  ║\n', best.kit_price_USD);
    fprintf('║ Efficiency:  %6.1f Wh/km             ║\n', best.wh_per_km);
    fprintf('║ Motor η:     %6.0f%%                  ║\n', best.motor_eff*100);
    fprintf('╚══════════════════════════════════════╝\n');

    % ── Plot optimizer results ────────────────────────────────────────
    plot_optimizer_results(grid_results, best_idx, target.priority);
end

function plot_optimizer_results(tbl, best_idx, priority)
    fig = figure('Name','Component Sizing Optimizer','NumberTitle','off', ...
        'Position',[120 60 1000 680],'Color',[0.97 0.97 0.98]);

    % Color by motor type
    types  = unique(tbl.Type);
    cmap   = lines(length(types));
    colors = zeros(height(tbl),3);
    for i = 1:length(types)
        mask = tbl.Type == types(i);
        colors(mask,:) = repmat(cmap(i,:), sum(mask), 1);
    end

    % 1. Range vs Mass scatter
    ax1 = subplot(2,2,1); hold(ax1,'on');
    scatter(ax1, tbl.Mass_kg, tbl.Range_km, 60, colors, 'filled','MarkerFaceAlpha',0.7);
    scatter(ax1, tbl.Mass_kg(best_idx), tbl.Range_km(best_idx), 150, 'r', 'p','filled');
    xlabel(ax1,'Kit mass (kg)'); ylabel(ax1,'Range (km)');
    title(ax1,'Range vs Mass','FontWeight','bold');
    legend(ax1,[types; "★ Best"],'Location','best','FontSize',8);
    grid(ax1,'on');

    % 2. Range vs Price scatter
    ax2 = subplot(2,2,2); hold(ax2,'on');
    scatter(ax2, tbl.Price_USD, tbl.Range_km, 60, colors,'filled','MarkerFaceAlpha',0.7);
    scatter(ax2, tbl.Price_USD(best_idx), tbl.Range_km(best_idx), 150,'r','p','filled');
    xlabel(ax2,'Kit price ($)'); ylabel(ax2,'Range (km)');
    title(ax2,'Range vs Cost','FontWeight','bold');
    grid(ax2,'on');

    % 3. Efficiency vs Range
    ax3 = subplot(2,2,3); hold(ax3,'on');
    scatter(ax3, tbl.Wh_per_km, tbl.Range_km, 60, colors,'filled','MarkerFaceAlpha',0.7);
    scatter(ax3, tbl.Wh_per_km(best_idx), tbl.Range_km(best_idx), 150,'r','p','filled');
    xlabel(ax3,'Consumption (Wh/km)'); ylabel(ax3,'Range (km)');
    title(ax3,'Efficiency vs Range','FontWeight','bold');
    grid(ax3,'on');

    % 4. Top 5 combinations bar
    ax4 = subplot(2,2,4);
    n_show = min(5, height(tbl));
    [~,idx] = sortrows(tbl,'Range_km','descend');
    top5 = idx(1:n_show);
    labels = compose('%s\n+\n%s', ...
        extractBefore(tbl.Motor(top5)+"          ",10), ...
        extractBefore(tbl.Battery(top5)+"          ",10));
    bar(ax4, tbl.Range_km(top5), 'FaceColor',[0.2 0.5 0.8]);
    set(ax4,'XTick',1:n_show,'XTickLabel',cellstr(labels),...
        'XTickLabelRotation',0,'FontSize',7);
    ylabel(ax4,'Range (km)');
    title(ax4,'Top 5 Combinations','FontWeight','bold');
    grid(ax4,'on');

    sgtitle(fig, sprintf('Optimizer Results  (priority: %s)', priority), ...
        'FontSize',12,'FontWeight','bold');
    drawnow;
end
