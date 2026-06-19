classdef EBikeApp < matlab.apps.AppBase

    properties (Access = public)
        UIFigure            matlab.ui.Figure
        TabGroup            matlab.ui.container.TabGroup
        Tab1                matlab.ui.container.Tab
        Tab2                matlab.ui.container.Tab
        MainPanel           matlab.ui.container.Panel
        % Route
        MapButton           matlab.ui.control.Button
        ApiKeyField         matlab.ui.control.EditField
        ApiKeySaveBtn       matlab.ui.control.Button
        ApiKeyStatus        matlab.ui.control.Label
        OriginLabel         matlab.ui.control.Label
        DestLabel           matlab.ui.control.Label
        % Bike & Rider
        BikeWeightField     matlab.ui.control.NumericEditField
        RiderWeightField    matlab.ui.control.NumericEditField
        MaxSpeedField       matlab.ui.control.NumericEditField
        WheelRadiusField    matlab.ui.control.NumericEditField
        CdField             matlab.ui.control.NumericEditField
        FrontalAreaField    matlab.ui.control.NumericEditField
        CrField             matlab.ui.control.NumericEditField
        % Battery
        BattCapField        matlab.ui.control.NumericEditField
        BattVoltageField    matlab.ui.control.NumericEditField
        BattRintField       matlab.ui.control.NumericEditField
        BattChemDrop        matlab.ui.control.DropDown
        BattSOCInitField    matlab.ui.control.NumericEditField
        BattSoHField        matlab.ui.control.NumericEditField
        BattNSeriesField    matlab.ui.control.NumericEditField
        BattNParallelField  matlab.ui.control.NumericEditField
        PeukertField        matlab.ui.control.NumericEditField
        % Motor
        MotorPowerField     matlab.ui.control.NumericEditField
        MotorVoltageField   matlab.ui.control.NumericEditField
        MotorMaxTorqField   matlab.ui.control.NumericEditField
        MotorEffField       matlab.ui.control.NumericEditField
        MotorOmegaBaseField matlab.ui.control.NumericEditField
        MotorKtField        matlab.ui.control.NumericEditField
        MotorRphaseField    matlab.ui.control.NumericEditField
        MotorKironField     matlab.ui.control.NumericEditField
        NMotorsDrop         matlab.ui.control.DropDown
        PedalAssistDrop     matlab.ui.control.DropDown
        RegenSwitch         matlab.ui.control.RockerSwitch
        RegenEffField       matlab.ui.control.NumericEditField
        CSlipField          matlab.ui.control.NumericEditField
        EtaDrivetrainField  matlab.ui.control.NumericEditField
        CBearingField       matlab.ui.control.NumericEditField
        % Rider
        PRiderMaxField      matlab.ui.control.NumericEditField
        GearRatioField      matlab.ui.control.NumericEditField
        CadenceOptField     matlab.ui.control.NumericEditField
        % Scenarios tab
        ScenarioTable       matlab.ui.control.Table
        ScnNameField        matlab.ui.control.EditField
        ScnOriginField      matlab.ui.control.EditField
        ScnDestField        matlab.ui.control.EditField
        ScnPALDrop          matlab.ui.control.DropDown
        ScnMotorsDrop       matlab.ui.control.DropDown
        ScnBattAhField      matlab.ui.control.NumericEditField
        ScnSoCField         matlab.ui.control.NumericEditField
        ScnRegenSwitch      matlab.ui.control.RockerSwitch
        ScnAddButton        matlab.ui.control.Button
        ScnRemoveButton     matlab.ui.control.Button
        ScnClearButton      matlab.ui.control.Button
        ScnRunButton        matlab.ui.control.Button
        ScnStatusLabel      matlab.ui.control.Label
        % Run
        RunButton           matlab.ui.control.Button
        StatusLabel         matlab.ui.control.Label
        % Results
        RangeLabel          matlab.ui.control.Label
        RangeSubLabel       matlab.ui.control.Label
        TimeLabel           matlab.ui.control.Label
        EnergyLabel         matlab.ui.control.Label
        EffLabel            matlab.ui.control.Label
        SpeedAxes           matlab.ui.control.UIAxes
        SoCAxes             matlab.ui.control.UIAxes
    end

    properties (Access = private)
        OriginStr   string = ""
        DestStr     string = ""
        ApiKey      string
        DriveC      struct
        LastResults struct
        LastThermal struct
        LastInputs  struct
        PollTimer   timer
        ResultFile  string
        ServerPort  double = 8765
        TempDir     string = 'C:\Temp\ebike_gui'
        ScenarioList(:,1) struct  % array of scenario structs
    end

    properties (Access = private, Constant)
        % ── Palette ──────────────────────────────────────────────────
        C_BG        = [0.96 0.96 0.97]
        C_PANEL     = [1.00 1.00 1.00]
        C_HEADER_BG = [0.07 0.35 0.62]   % deep blue header
        C_BLUE      = [0.00 0.45 0.74]   % MATLAB blue
        C_BLUE_LT   = [0.85 0.92 0.97]   % light blue tint
        C_GREEN     = [0.13 0.55 0.13]
        C_GREEN_LT  = [0.88 0.96 0.88]
        C_ORANGE    = [0.85 0.45 0.00]
        C_ORANGE_LT = [0.99 0.93 0.85]
        C_PURPLE    = [0.45 0.18 0.69]
        C_PURPLE_LT = [0.94 0.89 0.98]
        C_RED       = [0.78 0.08 0.08]
        C_TEXT      = [0.15 0.15 0.15]
        C_SUBTEXT   = [0.45 0.45 0.45]
        C_BORDER    = [0.82 0.82 0.82]
        C_BTN_TXT   = [1.00 1.00 1.00]
    end

    methods (Access = private)

        function buildUI(app)
            W = 600; H = 800;
            app.UIFigure = uifigure( ...
                'Name',            'E-Bike Retrofit Range Estimator', ...
                'Position',        [100 60 W H], ...
                'Color',           app.C_BG, ...
                'Resize',          'on', ...
                'CloseRequestFcn', @(~,~) app.onClose());

            % ── Tab Group ─────────────────────────────────────────────
            app.TabGroup = uitabgroup(app.UIFigure, ...
                'Position', [0 0 W H]);

            app.Tab1 = uitab(app.TabGroup, 'Title', '  Simulator  ');
            app.Tab2 = uitab(app.TabGroup, 'Title', '  Scenarios  ');

            % ── Tab 1: Scrollable content ──────────────────────────────
            app.MainPanel = uipanel(app.Tab1, ...
                'Position',        [0 0 W H-30], ...
                'BackgroundColor', app.C_BG, ...
                'BorderType',      'none', ...
                'Scrollable',      'on');

            PW  = W - 24;
            pad = 12;
            y   = 2200;

            % ─────────────────────────────────────────────────────────
            % HELPERS
            % ─────────────────────────────────────────────────────────
            function y = section(title, accent, ypos, h)
                % White card with colored left accent bar
                uipanel(app.MainPanel, ...
                    'Position',        [pad ypos-h PW h], ...
                    'BackgroundColor', app.C_PANEL, ...
                    'BorderColor',     app.C_BORDER, ...
                    'BorderType',      'line');
                uipanel(app.MainPanel, ...
                    'Position',        [pad ypos-h 4 h], ...
                    'BackgroundColor', accent, ...
                    'BorderType',      'none');
                % Title row with tinted background
                uipanel(app.MainPanel, ...
                    'Position',        [pad+4 ypos-36 PW-4 36], ...
                    'BackgroundColor', accent.*0.15 + [0.85 0.85 0.85], ...
                    'BorderType',      'none');
                uilabel(app.MainPanel, ...
                    'Position',        [pad+14 ypos-32 PW-18 24], ...
                    'Text',            title, ...
                    'FontSize',        12, 'FontWeight','bold', ...
                    'FontColor',       accent, ...
                    'BackgroundColor', 'none');
                y = ypos - 62;
            end

            function fld = row(lbl, ypos, val, unit, tip)
                % Two-column row: label | field + unit
                uilabel(app.MainPanel, ...
                    'Position',        [pad+14 ypos 185 22], ...
                    'Text',            lbl, ...
                    'FontSize',        11, 'FontColor',app.C_TEXT, ...
                    'BackgroundColor', app.C_PANEL);
                fld = uieditfield(app.MainPanel,'numeric', ...
                    'Position',        [pad+205 ypos 105 24], ...
                    'Value',           val, 'FontSize',11, ...
                    'BackgroundColor', app.C_BG, ...
                    'FontColor',       app.C_TEXT);
                uilabel(app.MainPanel, ...
                    'Position',        [pad+316 ypos 70 22], ...
                    'Text',            unit, 'FontSize',10, ...
                    'FontColor',       app.C_SUBTEXT, ...
                    'BackgroundColor', app.C_PANEL);
                if nargin > 4, fld.Tooltip = tip; end
            end

            function dropfld = droprow(lbl, ypos, items, val)
                uilabel(app.MainPanel, ...
                    'Position',        [pad+14 ypos 185 22], ...
                    'Text',            lbl, 'FontSize',11, ...
                    'FontColor',       app.C_TEXT, ...
                    'BackgroundColor', app.C_PANEL);
                dropfld = uidropdown(app.MainPanel, ...
                    'Position',        [pad+205 ypos 160 24], ...
                    'Items',           items, 'Value',val, ...
                    'FontSize',        11, ...
                    'BackgroundColor', app.C_BG, ...
                    'FontColor',       app.C_TEXT);
            end

            function y = sep(ypos)
                uipanel(app.MainPanel, ...
                    'Position',        [pad+14 ypos PW-18 1], ...
                    'BackgroundColor', app.C_BORDER,'BorderType','none');
                y = ypos - 8;
            end

            % ═════════════════════════════════════════════════════════
            % HEADER BANNER
            % ═════════════════════════════════════════════════════════
            uipanel(app.MainPanel, ...
                'Position',        [0 y-64 W+24 64], ...
                'BackgroundColor', app.C_HEADER_BG, ...
                'BorderType',      'none');
            uilabel(app.MainPanel, ...
                'Position',        [pad+6 y-50 400 28], ...
                'Text',            'E-Bike Retrofit Range Estimator', ...
                'FontSize',        16,'FontWeight','bold', ...
                'FontColor',       [1 1 1], ...
                'BackgroundColor', 'none');
            uilabel(app.MainPanel, ...
                'Position',        [pad+6 y-66 400 18], ...
                'Text',            'Zewail City  ·  REE Graduation Project  ·  Phase 2', ...
                'FontSize',        9, 'FontColor',[0.75 0.87 0.97], ...
                'BackgroundColor', 'none');
            y = y - 76;

            % ═════════════════════════════════════════════════════════
            % ROUTE CARD
            % ═════════════════════════════════════════════════════════
            y = y - 8;
            y = section('  Route', app.C_BLUE, y, 178);

            % API Key row
            uilabel(app.MainPanel, ...
                'Position',        [pad+14 y 90 22], ...
                'Text',            'API Key', ...
                'FontSize',        11, 'FontColor', app.C_TEXT, ...
                'BackgroundColor', app.C_PANEL);
            app.ApiKeyField = uieditfield(app.MainPanel,'text', ...
                'Position',        [pad+105 y 280 24], ...
                'Placeholder',     'Enter Google Maps API key...', ...
                'FontSize',        10);
            app.ApiKeySaveBtn = uibutton(app.MainPanel,'push', ...
                'Position',        [pad+395 y 60 24], ...
                'Text',            'Save', ...
                'FontSize',        10, 'FontWeight','bold', ...
                'BackgroundColor', app.C_BLUE, ...
                'FontColor',       app.C_BTN_TXT, ...
                'ButtonPushedFcn', @(~,~) app.saveApiKey());
            app.ApiKeyStatus = uilabel(app.MainPanel, ...
                'Position',        [pad+465 y 100 22], ...
                'Text',            '', ...
                'FontSize',        9, 'FontColor', app.C_GREEN, ...
                'BackgroundColor', app.C_PANEL);
            % Pre-fill if key already stored
            try
                stored = ebike.get_api_key();
                app.ApiKeyField.Value = char(stored);
                app.ApiKeyStatus.Text = '✓ Saved';
                app.ApiKeyStatus.FontColor = app.C_GREEN;
            catch
                app.ApiKeyStatus.Text = 'Not set';
                app.ApiKeyStatus.FontColor = app.C_RED;
            end
            y = y - 32;

            app.MapButton = uibutton(app.MainPanel,'push', ...
                'Position',        [pad+14 y 175 32], ...
                'Text',            '  Open Map  →', ...
                'FontSize',        12,'FontWeight','bold', ...
                'BackgroundColor', app.C_BLUE, ...
                'FontColor',       app.C_BTN_TXT, ...
                'ButtonPushedFcn', @(~,~) app.openMap());
            y = y - 36;

            app.OriginLabel = uilabel(app.MainPanel, ...
                'Position',        [pad+14 y PW-18 20], ...
                'Text',            'Start:  —', ...
                'FontSize',        10,'FontColor',app.C_GREEN, ...
                'BackgroundColor', app.C_PANEL);
            y = y - 22;
            app.DestLabel = uilabel(app.MainPanel, ...
                'Position',        [pad+14 y PW-18 20], ...
                'Text',            'End:  —', ...
                'FontSize',        10,'FontColor',app.C_RED, ...
                'BackgroundColor', app.C_PANEL);
            y = y - 10;

            % ═════════════════════════════════════════════════════════
            % BIKE & RIDER CARD
            % ═════════════════════════════════════════════════════════
            y = y - 8;
            y = section('  Bike & Rider', app.C_GREEN, y, 304);

            app.BikeWeightField  = row('Bike weight',        y, 18,    'kg',   'Frame + motor + battery combined'); y=y-36;
            app.RiderWeightField = row('Rider weight',       y, 75,    'kg',   'Rider body weight');                y=y-36;
            app.MaxSpeedField    = row('Max assisted speed', y, 25,    'km/h', 'Motor cuts off above this speed');  y=y-36;
            app.WheelRadiusField = row('Wheel radius',       y, 0.34,  'm',    '26"=0.33  28"=0.34  29"=0.37');    y=y-36;
            y = sep(y);
            app.CdField          = row('Drag coeff  Cd',     y, 1.0,   '—',    'Upright ≈1.0   Crouched ≈0.7');    y=y-36;
            app.FrontalAreaField = row('Frontal area  A',    y, 0.5,   'm²',   'Upright ≈0.5   Crouched ≈0.4');    y=y-36;
            app.CrField          = row('Rolling resist  Cr', y, 0.005, '—',    'Asphalt ≈0.005   Gravel ≈0.012');  y=y-36;

            % ═════════════════════════════════════════════════════════
            % BATTERY CARD
            % ═════════════════════════════════════════════════════════
            y = y - 8;
            y = section('  Battery', app.C_ORANGE, y, 429);

            app.BattCapField     = row('Capacity',            y, 10,    'Ah',  'Typical retrofit: 10–15 Ah');   y=y-36;
            app.BattVoltageField = row('Nominal voltage',     y, 36,    'V',   '36V or 48V systems');           y=y-36;
            app.BattRintField    = row('Internal R₀',         y, 0.1,   'Ω',   'Series resistance ≈0.05–0.15'); y=y-36;
            app.BattNSeriesField = row('Cells in series',     y, 10,    '—',   '36V pack = 10S (LiNMC)');       y=y-36;
            app.BattNParallelField = row('Cells parallel',    y, 1,     '—',   'Parallel groups for capacity');  y=y-36;
            y = sep(y);
            app.BattChemDrop = droprow('Chemistry', y, ...
                {'Li-ion (NMC)','LiFePO4','Lead-acid'}, 'Li-ion (NMC)');
            y = y - 36;
            app.BattSOCInitField = row('Initial SoC',         y, 100,   '%',   'Starting charge (100%=full)');   y=y-36;
            app.BattSoHField     = row('State of Health',     y, 100,   '%',   '100%=new  80%=end-of-life');     y=y-36;
            app.PeukertField     = row('Peukert exponent',    y, 1.05,  '—',   'Li-ion≈1.05  Lead-acid≈1.2');   y=y-36;

            % ═════════════════════════════════════════════════════════
            % MOTOR CARD
            % ═════════════════════════════════════════════════════════
            y = y - 8;
            y = section('  Motor & Controller', app.C_PURPLE, y, 693);

            app.NMotorsDrop = droprow('Number of motors', y, ...
                {'1 — Single (rear hub)','2 — Dual (front+rear)'}, '1 — Single (rear hub)');
            y = y - 38;

            app.MotorPowerField    = row('Rated power',       y, 500,  'W',  'Per motor');                     y=y-36;
            app.MotorVoltageField  = row('Rated voltage',     y,  36,  'V');                                    y=y-36;
            app.MotorMaxTorqField  = row('Max torque',        y,  40,  'Nm', 'Hub motor ≈30–60 Nm');            y=y-36;
            app.MotorEffField      = row('Peak efficiency',   y,  88,  '%',  'Hub motors: 85–92%');             y=y-36;
            app.MotorOmegaBaseField= row('Base speed ω₀',    y,  80,  'rad/s','Above this: flux weakening');   y=y-36;
            y = sep(y);
            app.MotorKtField       = row('Torque const  Kt',  y, 0.20, 'Nm/A','Torque = Kt × I');              y=y-36;
            app.MotorRphaseField   = row('Phase resistance',  y, 0.15, 'Ω',  'Per phase winding resistance');  y=y-36;
            app.MotorKironField    = row('Iron loss coeff',   y, 0.005,'W·s²/rad²','Eddy+hysteresis losses'); y=y-36;
            y = sep(y);
            app.PedalAssistDrop = droprow('Pedal assist', y, ...
                {'0 — Off','1 — Low','2 — Medium','3 — High'}, '2 — Medium');
            y = y - 38;

            uilabel(app.MainPanel, ...
                'Position',        [pad+14 y 185 22], ...
                'Text',            'Regen braking', ...
                'FontSize',        11,'FontColor',app.C_TEXT, ...
                'BackgroundColor', app.C_PANEL);
            app.RegenSwitch = uiswitch(app.MainPanel,'rocker', ...
                'Position',        [pad+207 y+1 32 22], ...
                'Value',           'On','FontSize',10);
            y = y - 38;
            app.RegenEffField      = row('Regen efficiency',  y,  65,  '%',  'Energy recovered during braking'); y=y-36;
            y = sep(y);
            app.CSlipField         = row('Tire slip coeff',   y, 0.005,'—',  'Tire deformation loss ≈0.003–0.008'); y=y-36;
            app.EtaDrivetrainField = row('Drivetrain η',      y,  95,  '%',  'Chain/belt efficiency ≈92–97%');   y=y-36;
            app.CBearingField      = row('Bearing friction',  y,  1.0, 'N·s/m','Viscous drag per bearing');     y=y-36;
            y = sep(y);
            app.PRiderMaxField     = row('Rider max power',   y,  80,  'W',  'Sustained leg power ≈80–200W');   y=y-36;
            app.GearRatioField     = row('Gear ratio',        y,  3.0, '—',  'Chainring÷sprocket teeth');       y=y-36;
            app.CadenceOptField    = row('Optimal cadence',   y,  90,  'RPM','Most efficient pedal rate');       y=y-36;

            % ═════════════════════════════════════════════════════════
            % RUN BUTTON
            % ═════════════════════════════════════════════════════════
            y = y - 14;
            app.RunButton = uibutton(app.MainPanel,'push', ...
                'Position',        [pad y PW 40], ...
                'Text',            'Generate Drive Cycle & Estimate Range', ...
                'FontSize',        13,'FontWeight','bold', ...
                'BackgroundColor', app.C_BLUE, ...
                'FontColor',       app.C_BTN_TXT, ...
                'ButtonPushedFcn', @(~,~) app.onRun());
            y = y - 28;

            app.StatusLabel = uilabel(app.MainPanel, ...
                'Position',        [pad y PW 20], ...
                'Text',            'Select a route on the map, fill in specs, then click Run.', ...
                'FontSize',        10,'FontColor',app.C_SUBTEXT, ...
                'BackgroundColor', app.C_BG, ...
                'HorizontalAlignment','center');
            y = y - 16;

            % ═════════════════════════════════════════════════════════
            % RESULTS CARD
            % ═════════════════════════════════════════════════════════
            y = y - 8;
            y = section('  Results', app.C_GREEN, y, 444);

            % ── 3 KPI tiles ──────────────────────────────────────────
            TW = (PW - 28) / 3;

            function kpiTile(xpos, ypos, accent)
                uipanel(app.MainPanel, ...
                    'Position',        [xpos ypos TW 58], ...
                    'BackgroundColor', accent, ...
                    'BorderColor',     accent.*0.7, ...
                    'BorderType',      'line');
            end

            tx = pad + 14;
            kpiTile(tx,           y-58, app.C_GREEN_LT);
            kpiTile(tx+TW+6,      y-58, app.C_BLUE_LT);
            kpiTile(tx+2*(TW+6),  y-58, app.C_ORANGE_LT);

            app.RangeLabel = uilabel(app.MainPanel, ...
                'Position',        [tx+6 y-30 TW-8 24], ...
                'Text',            '— km', ...
                'FontSize',        17,'FontWeight','bold', ...
                'FontColor',       app.C_GREEN, ...
                'BackgroundColor', 'none');
            uilabel(app.MainPanel, ...
                'Position',        [tx+6 y-52 TW-8 18], ...
                'Text',            'Range', ...
                'FontSize',        9,'FontColor',app.C_SUBTEXT, ...
                'BackgroundColor', 'none');

            app.TimeLabel = uilabel(app.MainPanel, ...
                'Position',        [tx+TW+12 y-30 TW-8 24], ...
                'Text',            '— min', ...
                'FontSize',        17,'FontWeight','bold', ...
                'FontColor',       app.C_BLUE, ...
                'BackgroundColor', 'none');
            uilabel(app.MainPanel, ...
                'Position',        [tx+TW+12 y-52 TW-8 18], ...
                'Text',            'Trip time', ...
                'FontSize',        9,'FontColor',app.C_SUBTEXT, ...
                'BackgroundColor', 'none');

            app.EnergyLabel = uilabel(app.MainPanel, ...
                'Position',        [tx+2*(TW+6)+6 y-30 TW-8 24], ...
                'Text',            '— Wh', ...
                'FontSize',        17,'FontWeight','bold', ...
                'FontColor',       app.C_ORANGE, ...
                'BackgroundColor', 'none');
            uilabel(app.MainPanel, ...
                'Position',        [tx+2*(TW+6)+6 y-52 TW-8 18], ...
                'Text',            'Energy used', ...
                'FontSize',        9,'FontColor',app.C_SUBTEXT, ...
                'BackgroundColor', 'none');

            y = y - 68;

            app.RangeSubLabel = uilabel(app.MainPanel, ...
                'Position',        [pad+14 y PW-18 20], ...
                'Text',            'SoC: —    Efficiency: —    Peak power: —', ...
                'FontSize',        10,'FontColor',app.C_SUBTEXT, ...
                'BackgroundColor', app.C_PANEL);
            app.EffLabel = app.RangeSubLabel;
            y = y - 30;

            % View detailed results button (hidden until results are available)
            uibutton(app.MainPanel,'push', ...
                'Position',        [pad+14 y PW-18 28], ...
                'Text',            'View Detailed Results  ↗', ...
                'FontSize',        11,'FontWeight','bold', ...
                'BackgroundColor', app.C_GREEN, ...
                'FontColor',       app.C_BTN_TXT, ...
                'Tag',             'DetailBtn', ...
                'Enable',          'off', ...
                'ButtonPushedFcn', @(~,~) app.showDashboard(app.DriveC, app.LastResults, app.LastThermal));
            y = y - 36;

            % ── Axes ─────────────────────────────────────────────────
            app.SpeedAxes = uiaxes(app.MainPanel, ...
                'Position',        [pad+8 y-110 PW-16 114]);
            title(app.SpeedAxes, 'Speed Profile','FontSize',10,'FontWeight','bold');
            xlabel(app.SpeedAxes,'Time (min)','FontSize',9);
            ylabel(app.SpeedAxes,'km/h','FontSize',9);
            set(app.SpeedAxes,'Color',app.C_PANEL,'GridColor',app.C_BORDER, ...
                'XGrid','on','YGrid','on','Box','on','FontSize',9);
            y = y - 124;

            app.SoCAxes = uiaxes(app.MainPanel, ...
                'Position',        [pad+8 y-110 PW-16 114]);
            title(app.SoCAxes,'Battery State of Charge','FontSize',10,'FontWeight','bold');
            xlabel(app.SoCAxes,'Time (min)','FontSize',9);
            ylabel(app.SoCAxes,'SoC (%)','FontSize',9);
            set(app.SoCAxes,'Color',app.C_PANEL,'GridColor',app.C_BORDER, ...
                'XGrid','on','YGrid','on','Box','on','FontSize',9);
            ylim(app.SoCAxes,[0 105]);

            % ── Build Scenarios Tab ────────────────────────────────────
            app.buildScenariosTab(W, H);
        end

        function buildScenariosTab(app, W, H)
            TH = H - 30;  % tab content height
            pad = 10;

            % ── Background ────────────────────────────────────────────
            uipanel(app.Tab2,'Position',[0 0 W TH], ...
                'BackgroundColor',app.C_BG,'BorderType','none');

            % ── Header ────────────────────────────────────────────────
            uipanel(app.Tab2,'Position',[0 TH-50 W 50], ...
                'BackgroundColor',app.C_HEADER_BG,'BorderType','none');
            uilabel(app.Tab2,'Position',[pad TH-42 W-20 30], ...
                'Text','Multi-Scenario Comparison', ...
                'FontSize',14,'FontWeight','bold','FontColor',[1 1 1], ...
                'BackgroundColor','none');

            y = TH - 60;

            % ── Add Scenario Form ─────────────────────────────────────
            uipanel(app.Tab2,'Position',[pad y-195 W-2*pad 200], ...
                'BackgroundColor',app.C_PANEL,'BorderColor',app.C_BORDER, ...
                'BorderType','line');
            uipanel(app.Tab2,'Position',[pad y-195 4 200], ...
                'BackgroundColor',app.C_BLUE,'BorderType','none');
            uilabel(app.Tab2,'Position',[pad+10 y-22 W 20], ...
                'Text','  Add New Scenario', ...
                'FontSize',11,'FontWeight','bold','FontColor',app.C_BLUE, ...
                'BackgroundColor',app.C_PANEL);

            y = y - 32;

            % Name
            uilabel(app.Tab2,'Position',[pad+10 y 90 22],'Text','Name', ...
                'FontSize',10,'FontColor',app.C_TEXT,'BackgroundColor',app.C_PANEL);
            app.ScnNameField = uieditfield(app.Tab2,'text', ...
                'Position',[pad+105 y 200 24],'Value','Scenario 1', ...
                'FontSize',10,'BackgroundColor',app.C_BG);
            y = y - 30;

            % Origin
            uilabel(app.Tab2,'Position',[pad+10 y 90 22],'Text','Start', ...
                'FontSize',10,'FontColor',app.C_TEXT,'BackgroundColor',app.C_PANEL);
            app.ScnOriginField = uieditfield(app.Tab2,'text', ...
                'Position',[pad+105 y 360 24],'Value','30.0444,31.2357', ...
                'FontSize',10,'BackgroundColor',app.C_BG, ...
                'Tooltip','Address or lat,lon');
            y = y - 30;

            % Destination
            uilabel(app.Tab2,'Position',[pad+10 y 90 22],'Text','End', ...
                'FontSize',10,'FontColor',app.C_TEXT,'BackgroundColor',app.C_PANEL);
            app.ScnDestField = uieditfield(app.Tab2,'text', ...
                'Position',[pad+105 y 360 24],'Value','30.0600,31.2200', ...
                'FontSize',10,'BackgroundColor',app.C_BG, ...
                'Tooltip','Address or lat,lon');
            y = y - 30;

            % Overrides row 1: PAL + Motors + Battery
            uilabel(app.Tab2,'Position',[pad+10 y 90 22],'Text','Pedal assist', ...
                'FontSize',10,'FontColor',app.C_TEXT,'BackgroundColor',app.C_PANEL);
            app.ScnPALDrop = uidropdown(app.Tab2, ...
                'Position',[pad+105 y 120 24], ...
                'Items',{'0 — Off','1 — Low','2 — Medium','3 — High'}, ...
                'Value','2 — Medium','FontSize',10,'BackgroundColor',app.C_BG);

            uilabel(app.Tab2,'Position',[pad+240 y 55 22],'Text','Motors', ...
                'FontSize',10,'FontColor',app.C_TEXT,'BackgroundColor',app.C_PANEL);
            app.ScnMotorsDrop = uidropdown(app.Tab2, ...
                'Position',[pad+298 y 100 24], ...
                'Items',{'1 — Single','2 — Dual'}, ...
                'Value','1 — Single','FontSize',10,'BackgroundColor',app.C_BG);

            uilabel(app.Tab2,'Position',[pad+410 y 45 22],'Text','Regen', ...
                'FontSize',10,'FontColor',app.C_TEXT,'BackgroundColor',app.C_PANEL);
            app.ScnRegenSwitch = uiswitch(app.Tab2,'rocker', ...
                'Position',[pad+458 y+1 32 22],'Value','On','FontSize',9);
            y = y - 30;

            % Overrides row 2: Battery Ah + SoC init
            uilabel(app.Tab2,'Position',[pad+10 y 90 22],'Text','Battery (Ah)', ...
                'FontSize',10,'FontColor',app.C_TEXT,'BackgroundColor',app.C_PANEL);
            app.ScnBattAhField = uieditfield(app.Tab2,'numeric', ...
                'Position',[pad+105 y 80 24],'Value',10,'FontSize',10, ...
                'BackgroundColor',app.C_BG,'Tooltip','Battery capacity in Ah');

            uilabel(app.Tab2,'Position',[pad+200 y 60 22],'Text','Start SoC%', ...
                'FontSize',10,'FontColor',app.C_TEXT,'BackgroundColor',app.C_PANEL);
            app.ScnSoCField = uieditfield(app.Tab2,'numeric', ...
                'Position',[pad+265 y 65 24],'Value',100,'FontSize',10, ...
                'BackgroundColor',app.C_BG,'Tooltip','Initial charge 0-100%');
            y = y - 38;

            % Buttons row
            app.ScnAddButton = uibutton(app.Tab2,'push', ...
                'Position',[pad+10 y 120 30], ...
                'Text','+ Add Scenario', ...
                'FontSize',11,'FontWeight','bold', ...
                'BackgroundColor',app.C_BLUE,'FontColor',app.C_BTN_TXT, ...
                'ButtonPushedFcn',@(~,~) app.onScnAdd());

            app.ScnRemoveButton = uibutton(app.Tab2,'push', ...
                'Position',[pad+140 y 110 30], ...
                'Text','− Remove Last', ...
                'FontSize',11,'BackgroundColor',app.C_BG, ...
                'FontColor',app.C_TEXT, ...
                'ButtonPushedFcn',@(~,~) app.onScnRemove());

            app.ScnClearButton = uibutton(app.Tab2,'push', ...
                'Position',[pad+260 y 80 30], ...
                'Text','Clear All', ...
                'FontSize',11,'BackgroundColor',app.C_BG, ...
                'FontColor',app.C_TEXT, ...
                'ButtonPushedFcn',@(~,~) app.onScnClear());

            % ── Scenario Table ────────────────────────────────────────
            table_y = y - 30;
            table_h = 200;

            uilabel(app.Tab2,'Position',[pad table_y-24 W 22], ...
                'Text','  Scenarios to run:', ...
                'FontSize',11,'FontWeight','bold','FontColor',app.C_HEADER_BG, ...
                'BackgroundColor',app.C_BG);

            app.ScenarioTable = uitable(app.Tab2, ...
                'Position',  [pad table_y-table_h W-2*pad table_h], ...
                'ColumnName',{'#','Name','Origin','Destination','PAL','Motors','Batt Ah','SoC%','Regen'}, ...
                'ColumnWidth',{25 100 110 110 55 60 55 45 50}, ...
                'RowName',    {}, ...
                'FontSize',   10, ...
                'BackgroundColor', [1 1 1; 0.96 0.96 0.97], ...
                'ColumnEditable', false);

            % ── Run All Scenarios ─────────────────────────────────────
            run_y = table_y - table_h - 16;

            app.ScnRunButton = uibutton(app.Tab2,'push', ...
                'Position',   [pad run_y W-2*pad 42], ...
                'Text',       '▶  Run All Scenarios & Compare', ...
                'FontSize',   13,'FontWeight','bold', ...
                'BackgroundColor', app.C_BLUE, ...
                'FontColor',  app.C_BTN_TXT, ...
                'ButtonPushedFcn', @(~,~) app.onRunScenarios());

            app.ScnStatusLabel = uilabel(app.Tab2, ...
                'Position',   [pad run_y-26 W-2*pad 22], ...
                'Text',       'Add scenarios above, then click Run.', ...
                'FontSize',   10,'FontColor',app.C_SUBTEXT, ...
                'BackgroundColor',app.C_BG, ...
                'HorizontalAlignment','center');
        end

        % ── Scenario callbacks ───────────────────────────────────────
        function onScnAdd(app)
            sc.name        = char(app.ScnNameField.Value);
            sc.origin      = char(app.ScnOriginField.Value);
            sc.destination = char(app.ScnDestField.Value);
            sc.override.pedal_assist_level = str2double(app.ScnPALDrop.Value(1));
            sc.override.n_motors           = str2double(app.ScnMotorsDrop.Value(1));
            sc.override.batt_capacity_Ah   = app.ScnBattAhField.Value;
            sc.override.SoC_init           = app.ScnSoCField.Value / 100;
            sc.override.regen_enabled      = strcmp(app.ScnRegenSwitch.Value,'On');

            if isempty(sc.origin) || isempty(sc.destination)
                app.ScnStatusLabel.Text = 'Please enter start and end location.';
                app.ScnStatusLabel.FontColor = app.C_RED;
                return;
            end

            app.ScenarioList(end+1) = sc;
            app.refreshScenarioTable();

            % Auto-increment name
            n = length(app.ScenarioList) + 1;
            app.ScnNameField.Value = sprintf('Scenario %d', n);
            app.ScnStatusLabel.Text = sprintf('%d scenario(s) ready.', length(app.ScenarioList));
            app.ScnStatusLabel.FontColor = app.C_GREEN;
        end

        function onScnRemove(app)
            if isempty(app.ScenarioList), return; end
            app.ScenarioList(end) = [];
            app.refreshScenarioTable();
            app.ScnStatusLabel.Text = sprintf('%d scenario(s) remaining.', length(app.ScenarioList));
            app.ScnStatusLabel.FontColor = app.C_SUBTEXT;
        end

        function onScnClear(app)
            app.ScenarioList = struct([]);
            app.ScenarioTable.Data = {};
            app.ScnNameField.Value = 'Scenario 1';
            app.ScnStatusLabel.Text = 'Scenarios cleared.';
            app.ScnStatusLabel.FontColor = app.C_SUBTEXT;
        end

        function refreshScenarioTable(app)
            n = length(app.ScenarioList);
            data = cell(n, 9);
            for i = 1:n
                sc = app.ScenarioList(i);
                data{i,1} = i;
                data{i,2} = sc.name;
                data{i,3} = sc.origin;
                data{i,4} = sc.destination;
                data{i,5} = sc.override.pedal_assist_level;
                data{i,6} = sc.override.n_motors;
                data{i,7} = sc.override.batt_capacity_Ah;
                data{i,8} = sc.override.SoC_init * 100;
                data{i,9} = sc.override.regen_enabled;
            end
            app.ScenarioTable.Data = data;
        end

        function onRunScenarios(app)
            if isempty(app.ScenarioList)
                app.ScnStatusLabel.Text = 'No scenarios added yet.';
                app.ScnStatusLabel.FontColor = app.C_RED;
                return;
            end

            app.ScnRunButton.Enable = 'off';
            app.ScnStatusLabel.FontColor = app.C_BLUE;

            try
                root = fullfile(fileparts(mfilename('fullpath')),'..');
                addpath(fullfile(root,'src','drive_cycle'));
                addpath(fullfile(root,'src','api'));
                addpath(fullfile(root,'src','simulation'));
                addpath(fullfile(root,'src','analysis'));
                addpath(fullfile(root,'config'));

                % Build base inputs from Tab 1 fields
                base = app.collectInputs();

                n = length(app.ScenarioList);
                for i = 1:n
                    app.ScnStatusLabel.Text = sprintf('Running scenario %d / %d: %s ...', ...
                        i, n, app.ScenarioList(i).name);
                    drawnow;
                end

                run_scenarios(app.ScenarioList, base);

                app.ScnStatusLabel.Text = sprintf('Done — %d scenarios completed. Dashboard opened.', n);
                app.ScnStatusLabel.FontColor = app.C_GREEN;

            catch e
                app.ScnStatusLabel.Text = ['Error: ' e.message];
                app.ScnStatusLabel.FontColor = app.C_RED;
            end

            app.ScnRunButton.Enable = 'on';
        end

        function base = collectInputs(app)
            base.max_speed_kmh      = app.MaxSpeedField.Value;
            base.bike_mass_kg       = app.BikeWeightField.Value;
            base.rider_mass_kg      = app.RiderWeightField.Value;
            base.wheel_radius_m     = app.WheelRadiusField.Value;
            base.Cd                 = app.CdField.Value;
            base.frontal_area_m2    = app.FrontalAreaField.Value;
            base.Cr                 = app.CrField.Value;
            base.C_bearing          = app.CBearingField.Value;
            base.batt_capacity_Ah   = app.BattCapField.Value;
            base.batt_voltage_V     = app.BattVoltageField.Value;
            base.batt_R_int         = app.BattRintField.Value;
            base.batt_n_series      = app.BattNSeriesField.Value;
            base.batt_n_parallel    = app.BattNParallelField.Value;
            base.batt_chemistry     = app.BattChemDrop.Value;
            base.SoC_init           = app.BattSOCInitField.Value / 100;
            base.batt_SoH           = app.BattSoHField.Value / 100;
            base.peukert_n          = app.PeukertField.Value;
            base.n_motors           = str2double(app.NMotorsDrop.Value(1));
            base.motor_power_W      = app.MotorPowerField.Value;
            base.motor_voltage_V    = app.MotorVoltageField.Value;
            base.motor_max_torque   = app.MotorMaxTorqField.Value;
            base.motor_peak_eff     = app.MotorEffField.Value / 100;
            base.motor_omega_base   = app.MotorOmegaBaseField.Value;
            base.motor_Kt           = app.MotorKtField.Value;
            base.motor_R_phase      = app.MotorRphaseField.Value;
            base.motor_k_iron       = app.MotorKironField.Value;
            base.motor_T_tau        = 300;
            base.motor_T_max_wind   = 120;
            base.pedal_assist_level = str2double(app.PedalAssistDrop.Value(1));
            base.regen_enabled      = strcmp(app.RegenSwitch.Value,'On');
            base.regen_efficiency   = app.RegenEffField.Value / 100;
            base.C_slip             = app.CSlipField.Value;
            base.eta_drivetrain     = app.EtaDrivetrainField.Value / 100;
            base.P_rider_max        = app.PRiderMaxField.Value;
            base.gear_ratio         = app.GearRatioField.Value;
            base.cadence_opt        = app.CadenceOptField.Value;
            base.cadence_max        = 130;
            base.Kp_ctrl            = 50;
            base.Ki_ctrl            = 5;
            base.Vcutoff_cell       = 3.0;
        end

        % ── Map ───────────────────────────────────────────────────────
        function saveApiKey(app)
            key = strtrim(app.ApiKeyField.Value);
            if strlength(key) < 10
                app.ApiKeyStatus.Text = 'Invalid key';
                app.ApiKeyStatus.FontColor = app.C_RED;
                app.setStatus('API key is too short — check your key.','error');
                return;
            end
            ebike.set_api_key(key);
            app.ApiKeyStatus.Text = '✓ Saved';
            app.ApiKeyStatus.FontColor = app.C_GREEN;
            app.setStatus('API key saved successfully.','success');
        end

        function openMap(app)
            try
                app.ApiKey = ebike.get_api_key();
            catch
                app.setStatus('No API key set — enter it in the field above and click Save.','error'); return;
            end

            if ~exist(app.TempDir,'dir'), mkdir(app.TempDir); end

            src = fullfile(fileparts(mfilename('fullpath')),'route_selector.html');
            fid = fopen(src,'r'); raw = fread(fid,'*char')'; fclose(fid);
            html = strrep(raw,'YOUR_KEY_HERE',char(app.ApiKey));

            fid2 = fopen(fullfile(app.TempDir,'route_selector.html'),'w');
            fwrite(fid2,html); fclose(fid2);

            app.ResultFile = fullfile(app.TempDir,'route_result.json');
            if isfile(app.ResultFile), delete(app.ResultFile); end

            app.startServer();
            web(sprintf('http://localhost:%d/route_selector.html',app.ServerPort),'-browser');
            app.setStatus('Map opened in browser — confirm route then return here.','info');

            app.PollTimer = timer('ExecutionMode','fixedRate','Period',1.5, ...
                'TimerFcn',@(~,~) app.checkResult());
            start(app.PollTimer);
        end

        function startServer(app)
            server_py = fullfile(app.TempDir,'server.py');
            pid_file  = fullfile(app.TempDir,'server.pid');

            py_code = sprintf([...
                'import http.server, os\n' ...
                'PORT=%d\nDIR=r"%s"\n' ...
                'OUT=os.path.join(DIR,"route_result.json")\n' ...
                'PID_FILE=os.path.join(DIR,"server.pid")\n' ...
                'open(PID_FILE,"w").write(str(os.getpid()))\n' ...
                'class H(http.server.SimpleHTTPRequestHandler):\n' ...
                '    def __init__(self,*a,**k): super().__init__(*a,directory=DIR,**k)\n' ...
                '    def do_POST(self):\n' ...
                '        if self.path=="/save_route":\n' ...
                '            n=int(self.headers["Content-Length"])\n' ...
                '            open(OUT,"wb").write(self.rfile.read(n))\n' ...
                '            self.send_response(200); self.end_headers()\n' ...
                '            self.wfile.write(b"ok")\n' ...
                '    def log_message(self,*a): pass\n' ...
                'http.server.HTTPServer(("",PORT),H).serve_forever()\n'], ...
                app.ServerPort, app.TempDir);

            fid = fopen(server_py,'w'); fwrite(fid,py_code); fclose(fid);
            app.killServer();
            pause(0.5);
            system(sprintf('start /b python "%s"', server_py));
            for i = 1:20
                if isfile(pid_file), break; end
                pause(0.2);
            end
        end

        function killServer(app)
            pid_file = fullfile(app.TempDir,'server.pid');
            if isfile(pid_file)
                fid = fopen(pid_file,'r'); pid_str = strtrim(fread(fid,'*char')'); fclose(fid);
                if ~isempty(pid_str)
                    system(sprintf('taskkill /F /PID %s > nul 2>&1', pid_str));
                end
                delete(pid_file);
            end
            system(sprintf(['cmd /c "for /f "tokens=5" %%i in ' ...
                '(''netstat -ano ^| findstr LISTENING ^| findstr :%d'') ' ...
                'do taskkill /F /PID %%i" > nul 2>&1'], app.ServerPort));
        end

        function checkResult(app)
            if ~isfile(app.ResultFile), return; end
            try
                fid = fopen(app.ResultFile,'r');
                raw = fread(fid,'*char')'; fclose(fid);
                data = jsondecode(raw);
                app.OriginStr = string(data.origin);
                app.DestStr   = string(data.destination);
                app.OriginLabel.Text = "Start:  " + string(data.origin_label);
                app.DestLabel.Text   = "End:  "   + string(data.destination_label);
                app.MapButton.Text   = '  Change Route  →';
                app.setStatus('Route confirmed — fill in specs and click Run.','success');
                stop(app.PollTimer); delete(app.PollTimer);
                delete(app.ResultFile);
            catch
            end
        end

        % ── Run ───────────────────────────────────────────────────────
        function onRun(app)
            if app.OriginStr == "" || app.DestStr == ""
                app.setStatus('Please open the map and confirm a route first.','error');
                return;
            end
            app.RunButton.Enable = 'off';
            app.setStatus('Step 1 / 5 — Fetching route...','info');
            try
                root = fullfile(fileparts(mfilename('fullpath')),'..');
                addpath(fullfile(root,'src','drive_cycle'));
                addpath(fullfile(root,'src','api'));
                addpath(fullfile(root,'src','simulation'));
                addpath(fullfile(root,'src','analysis'));
                addpath(fullfile(root,'src','catalog'));
                addpath(fullfile(root,'config'));

                inputs.max_speed_kmh      = app.MaxSpeedField.Value;
                inputs.bike_mass_kg       = app.BikeWeightField.Value;
                inputs.rider_mass_kg      = app.RiderWeightField.Value;
                inputs.wheel_radius_m     = app.WheelRadiusField.Value;
                inputs.Cd                 = app.CdField.Value;
                inputs.frontal_area_m2    = app.FrontalAreaField.Value;
                inputs.Cr                 = app.CrField.Value;
                % Battery
                inputs.batt_capacity_Ah   = app.BattCapField.Value;
                inputs.batt_voltage_V     = app.BattVoltageField.Value;
                inputs.batt_R_int         = app.BattRintField.Value;
                inputs.batt_n_series      = app.BattNSeriesField.Value;
                inputs.batt_n_parallel    = app.BattNParallelField.Value;
                inputs.batt_chemistry     = app.BattChemDrop.Value;
                inputs.SoC_init           = app.BattSOCInitField.Value / 100;
                inputs.batt_SoH           = app.BattSoHField.Value / 100;
                inputs.peukert_n          = app.PeukertField.Value;
                % Motor
                inputs.n_motors           = str2double(app.NMotorsDrop.Value(1));
                inputs.motor_power_W      = app.MotorPowerField.Value;
                inputs.motor_voltage_V    = app.MotorVoltageField.Value;
                inputs.motor_max_torque   = app.MotorMaxTorqField.Value;
                inputs.motor_peak_eff     = app.MotorEffField.Value / 100;
                inputs.motor_omega_base   = app.MotorOmegaBaseField.Value;
                inputs.motor_Kt           = app.MotorKtField.Value;
                inputs.motor_R_phase      = app.MotorRphaseField.Value;
                inputs.motor_k_iron       = app.MotorKironField.Value;
                inputs.pedal_assist_level = str2double(app.PedalAssistDrop.Value(1));
                inputs.regen_enabled      = strcmp(app.RegenSwitch.Value,'On');
                inputs.regen_efficiency   = app.RegenEffField.Value / 100;
                inputs.C_slip             = app.CSlipField.Value;
                inputs.eta_drivetrain     = app.EtaDrivetrainField.Value / 100;
                inputs.C_bearing          = app.CBearingField.Value;
                inputs.P_rider_max        = app.PRiderMaxField.Value;
                inputs.gear_ratio         = app.GearRatioField.Value;
                inputs.cadence_opt        = app.CadenceOptField.Value;
                inputs.cadence_max        = 130;
                inputs.Kp_ctrl            = 50;
                inputs.Ki_ctrl            = 5;
                inputs.Vcutoff_cell       = 3.0;
                inputs.batt_R1            = 0.02;
                inputs.batt_C1            = 500;
                inputs.batt_R2            = 0.01;
                inputs.batt_C2            = 5000;
                inputs.motor_T_tau        = 300;
                inputs.motor_T_max_wind   = 120;

                app.setStatus('Step 2 / 5 — Decoding route & fetching elevation...','info');
                dc = generate_drive_cycle(app.OriginStr, app.DestStr, inputs);
                app.DriveC = dc;

                app.setStatus('Step 3 / 5 — Running Simulink powertrain model...','info');
                results = run_simulation(dc, inputs);

                % ── Update KPI tiles ─────────────────────────────────
                app.RangeLabel.Text = sprintf('%.1f km', results.range_km);
                app.TimeLabel.Text  = sprintf('%.0f min', dc.total_time_min);
                app.EnergyLabel.Text= sprintf('%.0f Wh', results.E_used_Wh);

                app.RangeSubLabel.Text = sprintf( ...
                    'SoC: 100%% → %.0f%%    |    %.1f Wh/km    |    Avg motor η: %.0f%%    |    Peak: %.0f W', ...
                    results.SoC_final*100, ...
                    results.E_used_Wh / max(dc.total_distance_km,0.1), ...
                    results.avg_motor_eff*100, ...
                    max(results.P_motor));

                % ── Step 4: Thermal analysis ─────────────────────────
                app.setStatus('Step 4 / 5 — Running thermal analysis...','info');
                thermal = thermal_analysis(dc, results, inputs);

                % ── Update KPI sub-label ──────────────────────────────
                app.RangeSubLabel.Text = sprintf( ...
                    'SoC: %.0f%% → %.0f%%  |  %.1f Wh/km  |  η motor: %.0f%%  |  Peak: %.0f W  |  Batt peak: %.0f°C', ...
                    results.SoC_init*100, results.SoC_final*100, ...
                    results.E_used_Wh / max(dc.total_distance_km,0.1), ...
                    results.avg_motor_eff*100, max(results.P_motor), thermal.T_batt_max);

                app.LastResults  = results;
                app.LastThermal  = thermal;
                app.LastInputs   = inputs;
                app.plotResults(dc, results, thermal);

                % Enable "View Detailed Results" button
                btn = findobj(app.MainPanel,'Tag','DetailBtn');
                if ~isempty(btn), btn.Enable = 'on'; end
                app.setStatus(sprintf('Done  ·  %.1f km  ·  %.0f Wh  ·  %.0f min  ·  Batt %.0f°C', ...
                    results.range_km, results.E_used_Wh, dc.total_time_min, thermal.T_batt_max), 'success');
            catch e
                app.setStatus(['Error: ' e.message],'error');
            end
            app.RunButton.Enable = 'on';
        end

        % ── Plots ─────────────────────────────────────────────────────
        function plotResults(app, dc, results, thermal)
            % ── Mini plots in main panel ──────────────────────────────
            cla(app.SpeedAxes);
            fill(app.SpeedAxes, ...
                [dc.time/60; flipud(dc.time/60)], ...
                [dc.speed*3.6; zeros(size(dc.speed))], ...
                app.C_BLUE_LT,'EdgeColor','none','FaceAlpha',0.5);
            hold(app.SpeedAxes,'on');
            plot(app.SpeedAxes,dc.time/60,dc.speed*3.6, ...
                'Color',app.C_BLUE,'LineWidth',1.5);
            hold(app.SpeedAxes,'off');

            cla(app.SoCAxes);
            fill(app.SoCAxes, ...
                [results.time/60; flipud(results.time/60)], ...
                [results.SoC*100; zeros(size(results.SoC))], ...
                app.C_GREEN_LT,'EdgeColor','none','FaceAlpha',0.6);
            hold(app.SoCAxes,'on');
            plot(app.SoCAxes,results.time/60,results.SoC*100, ...
                'Color',app.C_GREEN,'LineWidth',1.5);
            yline(app.SoCAxes,20,'--','Color',app.C_RED,'LineWidth',1.2);
            hold(app.SoCAxes,'off');
            ylim(app.SoCAxes,[0 105]);

            % ── Full dashboard ────────────────────────────────────────
            app.showDashboard(dc, results, thermal);
        end

        function showDashboard(app, dc, results, thermal)
            if nargin < 4, thermal = []; end
            t  = dc.time / 60;
            v  = dc.speed * 3.6;
            sl = dc.slope * 180 / pi;

            has_elev = isfield(dc,'coords') && isfield(dc,'elevation');
            if has_elev
                d_km = [0; cumsum(sqrt(sum( ...
                    diff(dc.coords*pi/180*6371000).^2,2)))]/1000;
            end

            soc_init = 100;
            if isfield(results,'SoC_init'), soc_init = results.SoC_init*100; end

            has_thermal = ~isempty(thermal) && isstruct(thermal);

            fig = figure('Name','Simulation Results Dashboard', ...
                'NumberTitle','off', ...
                'Position',[100 40 1200 780], ...
                'Color',[0.97 0.97 0.98]);

            % ── Header strip ─────────────────────────────────────────
            annotation(fig,'textbox',[0 0.96 1 0.04], ...
                'String', sprintf( ...
                  'Range: %.1f km  |  Energy: %.0f Wh (%.1f Wh/km)  |  Time: %.0f min  |  SoC: %.0f%%→%.0f%%  |  η: %.0f%%  |  Peak: %.0f W  |  F_aero: %.1f N  |  F_wind: %.1f N', ...
                  results.range_km, results.E_used_Wh, ...
                  results.E_used_Wh/max(dc.total_distance_km,0.1), ...
                  dc.total_time_min, soc_init, results.SoC_final*100, ...
                  results.avg_motor_eff*100, max(results.P_motor), ...
                  results.F_aero_mean, results.F_wind_mean), ...
                'FontSize',9,'FontWeight','bold', ...
                'Color',app.C_HEADER_BG,'BackgroundColor',[0.93 0.95 0.99], ...
                'EdgeColor','none','HorizontalAlignment','center', ...
                'VerticalAlignment','middle','FitBoxToText','off');

            % ── 1. Speed: target vs real ──────────────────────────────
            ax1 = subplot(2,3,1); hold(ax1,'on');
            if isfield(dc,'speed_target')
                plot(ax1,t,dc.speed_target*3.6,'--','Color',[0.6 0.6 0.6], ...
                    'LineWidth',1.2,'DisplayName','Target');
            end
            fill(ax1,[t;flipud(t)],[v;zeros(size(v))], ...
                app.C_BLUE_LT,'EdgeColor','none','FaceAlpha',0.4);
            plot(ax1,t,v,'Color',app.C_BLUE,'LineWidth',1.8,'DisplayName','Real');
            stop_idx = v<0.5 & [false;v(1:end-1)>=0.5];
            if any(stop_idx)
                scatter(ax1,t(stop_idx),zeros(sum(stop_idx),1), ...
                    40,app.C_RED,'v','filled','DisplayName','Stop');
            end
            xlabel(ax1,'Time (min)'); ylabel(ax1,'km/h');
            title(ax1,'Speed Profile  (Target vs Real)','FontWeight','bold');
            ylim(ax1,[0 max(v)*1.2+1]);
            legend(ax1,'Location','best','FontSize',8);
            grid(ax1,'on'); box(ax1,'on'); set(ax1,'Color','w','FontSize',10);

            % ── 2. Elevation + slope ──────────────────────────────────
            ax2 = subplot(2,3,2); hold(ax2,'on');
            if has_elev
                fill(ax2,[d_km;flipud(d_km)], ...
                    [dc.elevation;min(dc.elevation)*ones(size(dc.elevation))], ...
                    [0.88 0.78 0.62],'EdgeColor','none','FaceAlpha',0.5);
                plot(ax2,d_km,dc.elevation,'Color',[0.6 0.35 0.1],'LineWidth',1.8);
                yyaxis(ax2,'right');
                plot(ax2,dc.distance/1000,sl,'Color',[0.7 0.3 0],...
                    'LineWidth',0.8,'LineStyle',':');
                ylabel(ax2,'Slope (°)','Color',[0.7 0.3 0]);
                ax2.YAxis(2).Color=[0.7 0.3 0];
                yyaxis(ax2,'left');
            else
                text(ax2,0.5,0.5,'No elevation data','Units','normalized',...
                    'HorizontalAlignment','center');
            end
            xlabel(ax2,'Distance (km)'); ylabel(ax2,'Elevation (m)');
            title(ax2,'Elevation & Slope','FontWeight','bold');
            grid(ax2,'on'); box(ax2,'on'); set(ax2,'Color','w','FontSize',10);

            % ── 3. Motor power + regen ────────────────────────────────
            ax3 = subplot(2,3,3); hold(ax3,'on');
            P_prop  = max(results.P_motor,0);
            P_regen = min(results.P_batt, 0);
            fill(ax3,[t;flipud(t)],[P_prop;zeros(size(P_prop))], ...
                app.C_PURPLE_LT,'EdgeColor','none','FaceAlpha',0.5);
            plot(ax3,t,P_prop,'Color',app.C_PURPLE,'LineWidth',1.5,'DisplayName','Motor');
            if any(P_regen < -5)
                fill(ax3,[t;flipud(t)],[P_regen;zeros(size(P_regen))], ...
                    app.C_GREEN_LT,'EdgeColor','none','FaceAlpha',0.6);
                plot(ax3,t,P_regen,'Color',app.C_GREEN,'LineWidth',1.2,'DisplayName','Regen');
            end
            yline(ax3,0,'k-','LineWidth',0.8);
            xlabel(ax3,'Time (min)'); ylabel(ax3,'Power (W)');
            title(ax3,'Motor Power  (+Propulsion / −Regen)','FontWeight','bold');
            legend(ax3,'Location','best','FontSize',8);
            grid(ax3,'on'); box(ax3,'on'); set(ax3,'Color','w','FontSize',10);

            % ── 4. Battery SoC ────────────────────────────────────────
            ax4 = subplot(2,3,4); hold(ax4,'on');
            fill(ax4,[t;flipud(t)],[results.SoC*100;zeros(size(results.SoC))], ...
                app.C_GREEN_LT,'EdgeColor','none','FaceAlpha',0.6);
            plot(ax4,t,results.SoC*100,'Color',app.C_GREEN,'LineWidth',2);
            yline(ax4,20,'--','Color',app.C_RED,'LineWidth',1.5,'Label','  Empty 20%');
            yline(ax4,80,':','Color',app.C_ORANGE,'LineWidth',1,'Label','  Max rec 80%');
            scatter(ax4,t(1),  results.SoC(1)*100,  60,app.C_BLUE, 'o','filled');
            scatter(ax4,t(end),results.SoC(end)*100,60,app.C_GREEN,'o','filled');
            text(ax4,t(1),  results.SoC(1)*100+3, sprintf('  %.0f%%',results.SoC(1)*100), ...
                'FontSize',9,'Color',app.C_BLUE,'FontWeight','bold');
            text(ax4,t(end),results.SoC(end)*100+3,sprintf('  %.0f%%',results.SoC(end)*100),...
                'FontSize',9,'Color',app.C_GREEN,'FontWeight','bold');
            xlabel(ax4,'Time (min)'); ylabel(ax4,'SoC (%)');
            title(ax4,'Battery State of Charge','FontWeight','bold');
            ylim(ax4,[0 108]); grid(ax4,'on'); box(ax4,'on'); set(ax4,'Color','w','FontSize',10);

            % ── 5. Thermal analysis ───────────────────────────────────
            ax5 = subplot(2,3,5); hold(ax5,'on');
            if has_thermal
                fill(ax5,[t;flipud(t)], ...
                    [thermal.T_battery; thermal.T_ambient*ones(size(thermal.T_battery))], ...
                    [1 0.9 0.8],'EdgeColor','none','FaceAlpha',0.5);
                plot(ax5,t,thermal.T_battery,'Color',[0.85 0.33 0],'LineWidth',1.8, ...
                    'DisplayName','Battery');
                plot(ax5,t,thermal.T_motor,'Color',app.C_PURPLE,'LineWidth',1.5, ...
                    'DisplayName','Motor');
                yline(ax5,thermal.T_batt_limit,'--r','LineWidth',1.2, ...
                    'Label',sprintf(' Batt limit %.0f°C',thermal.T_batt_limit));
                yline(ax5,thermal.T_ambient,'--','Color',[0.6 0.6 0.6],'LineWidth',1, ...
                    'Label',sprintf(' Ambient %.0f°C',thermal.T_ambient));
                legend(ax5,'Location','best','FontSize',8);
                title_str = sprintf('Thermal  (Batt %.0f°C  Motor %.0f°C)', ...
                    thermal.T_batt_max, thermal.T_motor_max);
            else
                text(ax5,0.5,0.5,'Thermal data unavailable','Units','normalized',...
                    'HorizontalAlignment','center','FontSize',11);
                title_str = 'Thermal Analysis';
            end
            xlabel(ax5,'Time (min)'); ylabel(ax5,'Temperature (°C)');
            title(ax5,title_str,'FontWeight','bold');
            grid(ax5,'on'); box(ax5,'on'); set(ax5,'Color','w','FontSize',10);

            % ── 6. Force breakdown bar ────────────────────────────────
            ax6 = subplot(2,3,6);
            F_labels = {'F_{aero}','F_{roll}','F_{slip}','F_{bearing}'};
            F_vals   = [results.F_aero_mean, results.F_roll_mean, ...
                        results.F_slip_mean, results.F_bearing_mean];
            F_colors = [app.C_BLUE; app.C_ORANGE; [0.6 0.2 0.8]; [0.5 0.5 0.5]];
            b = bar(ax6, F_vals, 'FaceColor','flat');
            b.CData = F_colors;
            set(ax6,'XTickLabel',F_labels,'FontSize',10);
            ylabel(ax6,'Mean Force (N)');
            title(ax6,'Resistance Force Breakdown','FontWeight','bold');
            grid(ax6,'on'); box(ax6,'on'); set(ax6,'Color','w');
            % Add wind annotation
            if isfield(results,'F_wind_mean') && abs(results.F_wind_mean) > 0.5
                wind_lbl = sprintf('Wind: %.1f N (%s)', abs(results.F_wind_mean), ...
                    app.ternary(results.F_wind_mean>0,'headwind','tailwind'));
                text(ax6,0.98,0.95,wind_lbl,'Units','normalized', ...
                    'HorizontalAlignment','right','FontSize',9, ...
                    'Color',app.ternary(results.F_wind_mean>0,app.C_RED,app.C_GREEN));
            end

            % ── Consistent styling ────────────────────────────────────
            for ax = [ax1 ax2 ax3 ax4 ax5 ax6]
                ax.GridColor = [0.85 0.85 0.85];
                ax.TickDir   = 'out';
                ax.LineWidth = 0.8;
            end

            drawnow;
        end

        % ── Helpers ───────────────────────────────────────────────────
        function v = ternary(~, cond, a, b)
            if cond, v = a; else, v = b; end
        end

        function setStatus(app, msg, level)
            app.StatusLabel.Text = msg;
            switch level
                case 'success', app.StatusLabel.FontColor = app.C_GREEN;
                case 'error',   app.StatusLabel.FontColor = app.C_RED;
                otherwise,      app.StatusLabel.FontColor = app.C_BLUE;
            end
            drawnow;
        end

        function onClose(app)
            app.killServer();
            if ~isempty(app.PollTimer) && isvalid(app.PollTimer)
                stop(app.PollTimer); delete(app.PollTimer);
            end
            delete(app.UIFigure);
        end

    end

    methods (Access = public)
        function app = EBikeApp()
            buildUI(app);
            if nargout == 0, clear app; end
        end

        function delete(app)
            if ~isempty(app.PollTimer) && isvalid(app.PollTimer)
                stop(app.PollTimer); delete(app.PollTimer);
            end
        end
    end
end
