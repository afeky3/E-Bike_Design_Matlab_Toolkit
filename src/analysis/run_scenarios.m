function results_table = run_scenarios(scenarios, bike_inputs)
%RUN_SCENARIOS  Run multiple route/condition scenarios and compare results.
%
%   results_table = run_scenarios(scenarios, bike_inputs)
%
%   scenarios: struct array, each with fields:
%     .name        - display label
%     .origin      - start "lat,lon" or address
%     .destination - end "lat,lon" or address
%     .SoC_init    - starting SoC (0-1), default 1.0
%     .override    - optional struct to override any bike_inputs field
%
%   bike_inputs: standard inputs struct (same as run_simulation)
%
%   Returns results_table: table with one row per scenario

    this_dir = fileparts(mfilename('fullpath'));
    addpath(fullfile(this_dir, '..', 'drive_cycle'));
    addpath(fullfile(this_dir, '..', 'api'));
    addpath(fullfile(this_dir, '..', 'simulation'));
    addpath(fullfile(this_dir, '..', '..', 'config'));

    n = length(scenarios);

    % Pre-allocate result arrays
    names       = strings(n,1);
    ranges      = zeros(n,1);
    soc_start   = zeros(n,1);
    soc_end     = zeros(n,1);
    energy_Wh   = zeros(n,1);
    wh_per_km   = zeros(n,1);
    trip_min    = zeros(n,1);
    avg_eta     = zeros(n,1);
    peak_W      = zeros(n,1);
    human_Wh    = zeros(n,1);
    dist_km     = zeros(n,1);
    n_stops     = zeros(n,1);
    F_aero_N    = zeros(n,1);
    F_wind_N    = zeros(n,1);
    status_msgs = strings(n,1);

    % Store full results for plotting
    all_dc      = cell(n,1);
    all_results = cell(n,1);

    fprintf('\n╔══════════════════════════════════════════════════════╗\n');
    fprintf(  '║         MULTI-SCENARIO SIMULATION RUNNER             ║\n');
    fprintf(  '╚══════════════════════════════════════════════════════╝\n\n');

    for i = 1:n
        sc = scenarios(i);
        names(i) = string(sc.name);
        fprintf('[%d/%d] %s\n', i, n, sc.name);

        try
            % Merge overrides
            inp = bike_inputs;
            if isfield(sc, 'SoC_init')
                inp.SoC_init = sc.SoC_init;
            end
            if isfield(sc, 'override') && ~isempty(sc.override)
                ov_fields = fieldnames(sc.override);
                for k = 1:length(ov_fields)
                    inp.(ov_fields{k}) = sc.override.(ov_fields{k});
                end
            end

            % Generate drive cycle
            dc = generate_drive_cycle(sc.origin, sc.destination, inp);

            % Run simulation
            res = run_simulation(dc, inp);

            % Store
            all_dc{i}      = dc;
            all_results{i} = res;

            ranges(i)    = res.range_km;
            soc_start(i) = res.SoC_init * 100;
            soc_end(i)   = res.SoC_final * 100;
            energy_Wh(i) = res.E_used_Wh;
            wh_per_km(i) = res.E_used_Wh / max(dc.total_distance_km, 0.1);
            trip_min(i)  = dc.total_time_min;
            avg_eta(i)   = res.avg_motor_eff * 100;
            peak_W(i)    = max(res.P_motor);
            human_Wh(i)  = res.E_human_Wh;
            dist_km(i)   = dc.total_distance_km;
            n_stops(i)   = dc.n_stops;
            F_aero_N(i)  = res.F_aero_mean;
            F_wind_N(i)  = res.F_wind_mean;
            status_msgs(i) = "OK";

            fprintf('   Range: %.1f km | SoC: %.0f%%→%.0f%% | %.1f Wh/km | η=%.0f%%\n\n', ...
                res.range_km, soc_start(i), soc_end(i), wh_per_km(i), avg_eta(i));

        catch e
            status_msgs(i) = string(e.message);
            fprintf('   ERROR: %s\n\n', e.message);
        end
    end

    % ── Build comparison table ────────────────────────────────────────
    results_table = table(names, dist_km, ranges, soc_start, soc_end, ...
        energy_Wh, wh_per_km, trip_min, n_stops, avg_eta, peak_W, ...
        human_Wh, F_aero_N, F_wind_N, status_msgs, ...
        'VariableNames', { ...
        'Scenario','Distance_km','Range_km','SoC_start_pct','SoC_end_pct', ...
        'Energy_Wh','Wh_per_km','Time_min','Stops','Motor_eff_pct', ...
        'Peak_power_W','Human_Wh','F_aero_N','F_wind_N','Status'});

    results_table.Properties.UserData.dc      = all_dc;
    results_table.Properties.UserData.results = all_results;

    % ── Print summary ─────────────────────────────────────────────────
    fprintf('╔══════════════════════════════════════════════════════╗\n');
    fprintf('║                   RESULTS SUMMARY                    ║\n');
    fprintf('╠══════════════════════════════════════════════════════╣\n');
    fprintf('║ %-22s %8s %8s %8s ║\n', 'Scenario', 'Range', 'Wh/km', 'η motor');
    fprintf('╠══════════════════════════════════════════════════════╣\n');
    for i = 1:n
        if status_msgs(i) == "OK"
            fprintf('║ %-22s %6.1f km %6.1f    %6.0f%%  ║\n', ...
                extractBefore(names(i)+"                      ",23), ...
                ranges(i), wh_per_km(i), avg_eta(i));
        else
            fprintf('║ %-22s  FAILED                         ║\n', ...
                extractBefore(names(i)+"                      ",23));
        end
    end
    fprintf('╚══════════════════════════════════════════════════════╝\n');

    % ── Plot comparison dashboard ─────────────────────────────────────
    ok = find(status_msgs == "OK");
    if length(ok) >= 2
        plot_scenario_comparison(results_table, ok, all_dc, all_results);
    end
end

% ─────────────────────────────────────────────────────────────────────
function plot_scenario_comparison(tbl, ok, all_dc, all_results)
    colors = lines(length(ok));
    fig = figure('Name','Scenario Comparison','NumberTitle','off', ...
        'Position',[100 60 1100 750],'Color',[0.97 0.97 0.98]);

    % 1. Range bar chart
    ax1 = subplot(2,3,1);
    bar(ax1, tbl.Range_km(ok), 'FaceColor','flat', 'CData', colors);
    set(ax1,'XTickLabel', tbl.Scenario(ok), 'XTickLabelRotation',15);
    ylabel(ax1,'Range (km)'); title(ax1,'Range','FontWeight','bold');
    grid(ax1,'on');

    % 2. Energy bar chart
    ax2 = subplot(2,3,2);
    bar(ax2, tbl.Wh_per_km(ok), 'FaceColor','flat','CData', colors);
    set(ax2,'XTickLabel', tbl.Scenario(ok),'XTickLabelRotation',15);
    ylabel(ax2,'Wh/km'); title(ax2,'Energy Consumption','FontWeight','bold');
    grid(ax2,'on');

    % 3. Motor efficiency bar
    ax3 = subplot(2,3,3);
    bar(ax3, tbl.Motor_eff_pct(ok), 'FaceColor','flat','CData', colors);
    set(ax3,'XTickLabel', tbl.Scenario(ok),'XTickLabelRotation',15);
    ylabel(ax3,'η (%)'); title(ax3,'Avg Motor Efficiency','FontWeight','bold');
    ylim(ax3,[0 100]); grid(ax3,'on');

    % 4. SoC curves
    ax4 = subplot(2,3,4); hold(ax4,'on');
    for k = 1:length(ok)
        i = ok(k);
        if ~isempty(all_results{i})
            t = all_results{i}.time/60;
            s = all_results{i}.SoC*100;
            plot(ax4, t, s, 'LineWidth',1.8,'Color',colors(k,:), ...
                'DisplayName', char(tbl.Scenario(i)));
        end
    end
    yline(ax4,20,'--r','LineWidth',1,'Label','Empty');
    xlabel(ax4,'Time (min)'); ylabel(ax4,'SoC (%)');
    title(ax4,'Battery SoC Comparison','FontWeight','bold');
    legend(ax4,'Location','northeast','FontSize',8);
    ylim(ax4,[0 105]); grid(ax4,'on');

    % 5. Speed profiles
    ax5 = subplot(2,3,5); hold(ax5,'on');
    for k = 1:length(ok)
        i = ok(k);
        if ~isempty(all_dc{i})
            t = all_dc{i}.time/60;
            v = all_dc{i}.speed*3.6;
            plot(ax5,t,v,'LineWidth',1.5,'Color',colors(k,:), ...
                'DisplayName',char(tbl.Scenario(i)));
        end
    end
    xlabel(ax5,'Time (min)'); ylabel(ax5,'Speed (km/h)');
    title(ax5,'Speed Profiles','FontWeight','bold');
    legend(ax5,'Location','northeast','FontSize',8);
    grid(ax5,'on');

    % 6. Force breakdown radar-style bar
    ax6 = subplot(2,3,6);
    F_data = [tbl.F_aero_N(ok), tbl.F_wind_N(ok)];
    bar(ax6, F_data, 'grouped');
    set(ax6,'XTickLabel',tbl.Scenario(ok),'XTickLabelRotation',15);
    legend(ax6,{'F_{aero}','F_{wind}'},'Location','northeast','FontSize',8);
    ylabel(ax6,'Force (N)'); title(ax6,'Mean Aero & Wind Forces','FontWeight','bold');
    grid(ax6,'on');

    sgtitle(fig,'Multi-Scenario Comparison','FontSize',13,'FontWeight','bold');
    drawnow;
end
