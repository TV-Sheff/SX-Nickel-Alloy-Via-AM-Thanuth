function Rosenthal3DExplorer
    bg = [0.965 0.972 0.985];
    navy = [0.13 0.20 0.31];
    accent = [0.91 0.41 0.12];

    in738 = struct('name', 'IN738', 'A', 0.35, 'rho', 8177, ...
        'cp', 450, 'TmK', 1628, 'k', 9.8);
    cmsx4 = struct('name', 'CMSX-4', 'A', 0.35, 'rho', 8700, ...
        'cp', 397, 'TmK', 1653, 'k', 7.58);
    customProps = in738;
    customProps.name = 'Custom alloy';

    fig = uifigure('Name', 'Rosenthal 3D Explorer', ...
        'Position', [80 55 1530 960], 'Color', bg);

    root = uigridlayout(fig, [3 3]);
    root.RowHeight = {68, '1x', 142};
    root.ColumnWidth = {358, '2x', '1.10x'};
    root.Padding = [12 10 12 12];
    root.RowSpacing = 10;
    root.ColumnSpacing = 10;
    root.BackgroundColor = bg;

    header = uigridlayout(root, [2 1]);
    header.Layout.Row = 1;
    header.Layout.Column = [1 3];
    header.RowHeight = {36, 24};
    header.ColumnWidth = {'1x'};
    header.Padding = [8 0 8 0];
    header.RowSpacing = 0;
    header.BackgroundColor = bg;

    ttl = uilabel(header, 'Text', 'ROSENTHAL  |  3D MELT-POOL EXPLORER', ...
        'FontSize', 23, 'FontWeight', 'bold', 'FontColor', navy);
    ttl.Layout.Row = 1;
    sub = uilabel(header, 'Text', ...
        'Steady-state point source  |  semi-infinite solid  |  scan direction: +x', ...
        'FontSize', 12, 'FontColor', [0.38 0.44 0.53]);
    sub.Layout.Row = 2;

    controls = uipanel(root, 'Title', 'MODEL INPUTS', ...
        'FontWeight', 'bold', 'ForegroundColor', navy, ...
        'BackgroundColor', [1 1 1]);
    controls.Layout.Row = [2 3];
    controls.Layout.Column = 1;

    c = uigridlayout(controls, [21 3]);
    c.ColumnWidth = {154, '1x', 84};
    c.RowHeight = {34, 32, 22, 27, 29, 27, 29, 27, 29, ...
        22, 27, 29, 32, 32, 32, 32, 32, 38, 38, 38, '1x'};
    c.Padding = [9 10 9 10];
    c.RowSpacing = 4;
    c.ColumnSpacing = 5;
    c.BackgroundColor = [1 1 1];

    lbl = uilabel(c, 'Text', 'Material preset', 'FontWeight', 'bold');
    lbl.Layout.Row = 1;
    lbl.Layout.Column = 1;
    preset = uidropdown(c, 'Items', {'Custom', 'IN738', 'CMSX-4'}, ...
        'Value', 'IN738');
    preset.Layout.Row = 1;
    preset.Layout.Column = [2 3];

    lbl = uilabel(c, 'Text', 'Alloy designation', 'FontSize', 11);
    lbl.Layout.Row = 2;
    lbl.Layout.Column = 1;
    edDesignation = uieditfield(c, 'text', 'Value', 'IN738', ...
        'Editable', 'off');
    edDesignation.Layout.Row = 2;
    edDesignation.Layout.Column = [2 3];

    sectionLabel(3, 'PROCESS PARAMETERS');
    [slP, edP] = sliderInput(4, 5, 'Laser power (W)', [20 600], 250, '%.0f', false);
    [slV, edV] = sliderInput(6, 7, 'Scan speed (mm/s)', [100 2500], 800, '%.0f', false);
    [slT0, edT0] = sliderInput(8, 9, 'Initial temperature (C)', [20 1100], 25, '%.0f', false);

    sectionLabel(10, 'MATERIAL PROPERTIES');
    [slA, edA] = sliderInput(11, 12, 'Absorptivity (0-1)', [0 1], 0.35, '%.2f', true);
    edK = numericInput(13, 'Conductivity (W/m K)', [0.1 200], 9.8, '%.2f');
    edRho = numericInput(14, 'Density (kg/m^3)', [1000 15000], 8177, '%.0f');
    edCp = numericInput(15, 'Specific heat (J/kg K)', [10 2000], 450, '%.0f');
    edTm = numericInput(16, 'Liquidus / Tm (K)', [1100 2400], 1628, '%.0f');
    edAlpha = numericInput(17, 'Diffusivity (m^2/s)', [0 Inf], ...
        9.8/(8177*450), '%.3e');
    edAlpha.Editable = 'off';

    btnReset = uibutton(c, 'push', 'Text', 'Reset', ...
        'BackgroundColor', [0.91 0.94 0.97]);
    btnReset.Layout.Row = 18;
    btnReset.Layout.Column = 1;
    btnPng = uibutton(c, 'push', 'Text', '3D PNG', ...
        'BackgroundColor', [0.91 0.94 0.97]);
    btnPng.Layout.Row = 18;
    btnPng.Layout.Column = 2;
    btnCsv = uibutton(c, 'push', 'Text', 'CSV', ...
        'BackgroundColor', [0.91 0.94 0.97]);
    btnCsv.Layout.Row = 18;
    btnCsv.Layout.Column = 3;

    btnSectionPng = uibutton(c, 'push', 'Text', 'Save transverse section PNG', ...
        'BackgroundColor', [0.91 0.94 0.97]);
    btnSectionPng.Layout.Row = 19;
    btnSectionPng.Layout.Column = [1 3];

    btnProfile = uibutton(c, 'push', 'Text', 'Rear-interface G and V profile', ...
        'BackgroundColor', [0.91 0.94 0.97]);
    btnProfile.Layout.Row = 20;
    btnProfile.Layout.Column = [1 2];
    btnProfileCsv = uibutton(c, 'push', 'Text', 'Profile CSV', ...
        'BackgroundColor', [0.91 0.94 0.97], 'FontSize', 10);
    btnProfileCsv.Layout.Row = 20;
    btnProfileCsv.Layout.Column = 3;

    note = uilabel(c, 'Text', ...
        'Cyan: rear solidifying centreline. Depth-avg G uses the rear boundary from the surface to the deepest point. Point-source model.', ...
        'WordWrap', 'on', 'FontSize', 11, ...
        'FontColor', [0.40 0.43 0.49], ...
        'VerticalAlignment', 'top');
    note.Layout.Row = 21;
    note.Layout.Column = [1 3];

    p3 = uipanel(root, 'Title', '3D TEMPERATURE FIELD AND MELTING ISOTHERM', ...
        'FontWeight', 'bold', 'BackgroundColor', [1 1 1]);
    p3.Layout.Row = 2;
    p3.Layout.Column = 2;
    ag = uigridlayout(p3, [1 1]);
    ag.RowHeight = {'1x'};
    ag.ColumnWidth = {'1x'};
    ag.Padding = [6 4 4 6];
    ax3 = uiaxes(ag);
    ax3.FontSize = 11;
    ax3.Box = 'on';
    view(ax3, -41, 25);

    sections = uigridlayout(root, [3 1]);
    sections.Layout.Row = 2;
    sections.Layout.Column = 3;
    sections.RowHeight = {'1x', '1x', '1x'};
    sections.ColumnWidth = {'1x'};
    sections.RowSpacing = 9;
    sections.Padding = [0 0 0 0];
    sections.BackgroundColor = bg;

    pTop = uipanel(sections, 'Title', 'TOP VIEW  |  z = 0', ...
        'FontWeight', 'bold', 'BackgroundColor', [1 1 1]);
    pTop.Layout.Row = 1;
    gTop = uigridlayout(pTop, [1 1]);
    gTop.Padding = [5 2 3 5];
    axTop = uiaxes(gTop);
    axTop.FontSize = 10;

    pSide = uipanel(sections, 'Title', 'LONGITUDINAL SECTION  |  y = 0', ...
        'FontWeight', 'bold', 'BackgroundColor', [1 1 1]);
    pSide.Layout.Row = 2;
    gSide = uigridlayout(pSide, [1 1]);
    gSide.Padding = [5 2 3 5];
    axSide = uiaxes(gSide);
    axSide.FontSize = 10;

    pCross = uipanel(sections, 'Title', 'TRANSVERSE SECTION', ...
        'FontWeight', 'bold', 'BackgroundColor', [1 1 1]);
    pCross.Layout.Row = 3;
    gCross = uigridlayout(pCross, [1 1]);
    gCross.Padding = [5 2 3 5];
    axCross = uiaxes(gCross);
    axCross.FontSize = 10;

    statsPanel = uipanel(root, 'Title', 'MODELLED MELT-POOL METRICS', ...
        'FontWeight', 'bold', 'BackgroundColor', [1 1 1]);
    statsPanel.Layout.Row = 3;
    statsPanel.Layout.Column = [2 3];
    stats = uigridlayout(statsPanel, [4 5]);
    stats.RowHeight = {28, 19, 28, 19};
    stats.ColumnWidth = {'1x', '1x', '1x', '1x', '1x'};
    stats.Padding = [8 4 8 4];
    stats.RowSpacing = 1;
    stats.ColumnSpacing = 5;

    metricNames = {'Absorbed power', 'Pool length', 'Pool width', ...
        'Pool depth', 'Transverse area', 'Width/depth', ...
        'Depth-avg G (rear)', 'Diffusivity', 'Rear-tip G', ...
        'Rear-tip cooling'};
    metricValues = cell(1, numel(metricNames));
    for j = 1:numel(metricNames)
        rowBase = 1 + 2*(j > 5);
        col = mod(j-1, 5) + 1;
        metricValues{j} = uilabel(stats, 'Text', '-', ...
            'FontSize', 16, 'FontWeight', 'bold', ...
            'FontColor', navy, 'HorizontalAlignment', 'center');
        metricValues{j}.Layout.Row = rowBase;
        metricValues{j}.Layout.Column = col;
        lab = uilabel(stats, 'Text', metricNames{j}, ...
            'FontSize', 10, 'HorizontalAlignment', 'center', ...
            'FontColor', [0.40 0.44 0.50]);
        lab.Layout.Row = rowBase + 1;
        lab.Layout.Column = col;
    end

    preset.ValueChangedFcn = @(~,~) onPreset();
    edDesignation.ValueChangedFcn = @(~,~) materialEdited();
    edK.ValueChangedFcn = @(~,~) materialEdited();
    edRho.ValueChangedFcn = @(~,~) materialEdited();
    edCp.ValueChangedFcn = @(~,~) materialEdited();
    edTm.ValueChangedFcn = @(~,~) materialEdited();
    btnReset.ButtonPushedFcn = @(~,~) resetDefaults();
    btnPng.ButtonPushedFcn = @(~,~) savePlot(ax3, 'Rosenthal3D_melt_pool.png');
    btnSectionPng.ButtonPushedFcn = @(~,~) savePlot(axCross, 'Rosenthal_transverse_section.png');
    btnCsv.ButtonPushedFcn = @(~,~) saveCsv();
    btnProfile.ButtonPushedFcn = @(~,~) showProfile();
    btnProfileCsv.ButtonPushedFcn = @(~,~) saveProfileCsv();

    result = struct();
    profileData = table();
    interfaceFig = [];
    axGradient = [];
    axVelocity = [];
    onPreset();

    function sectionLabel(rowNumber, wording)
        item = uilabel(c, 'Text', wording, 'FontSize', 11, ...
            'FontWeight', 'bold', 'FontColor', [0.18 0.36 0.55]);
        item.Layout.Row = rowNumber;
        item.Layout.Column = [1 3];
    end

    function [s, e] = sliderInput(rowText, rowSlider, wording, bounds, startValue, format, isMaterial)
        item = uilabel(c, 'Text', wording, 'FontSize', 12);
        item.Layout.Row = rowText;
        item.Layout.Column = [1 2];
        e = uieditfield(c, 'numeric', 'Limits', bounds, ...
            'Value', startValue, 'ValueDisplayFormat', format);
        e.Layout.Row = rowText;
        e.Layout.Column = 3;
        s = uislider(c, 'Limits', bounds, 'Value', startValue);
        s.MajorTicks = [];
        s.MinorTicks = [];
        s.Layout.Row = rowSlider;
        s.Layout.Column = [1 3];
        s.ValueChangedFcn = @(~,~) sliderChanged(s, e, isMaterial);
        e.ValueChangedFcn = @(~,~) editChanged(s, e, isMaterial);
    end

    function e = numericInput(rowNumber, wording, bounds, startValue, format)
        item = uilabel(c, 'Text', wording, 'FontSize', 11);
        item.Layout.Row = rowNumber;
        item.Layout.Column = [1 2];
        e = uieditfield(c, 'numeric', 'Limits', bounds, ...
            'Value', startValue, 'ValueDisplayFormat', format);
        e.Layout.Row = rowNumber;
        e.Layout.Column = 3;
    end

    function sliderChanged(s, e, isMaterial)
        if isMaterial
            e.Value = round(s.Value, 3);
        else
            e.Value = round(s.Value);
        end
        s.Value = e.Value;
        if isMaterial
            materialEdited();
        else
            refresh();
        end
    end

    function editChanged(s, e, isMaterial)
        s.Value = e.Value;
        if isMaterial
            materialEdited();
        else
            refresh();
        end
    end

    function properties = readMaterial()
        properties = struct('name', strtrim(edDesignation.Value), ...
            'A', edA.Value, 'rho', edRho.Value, 'cp', edCp.Value, ...
            'TmK', edTm.Value, 'k', edK.Value);
        if isempty(properties.name)
            properties.name = 'Custom alloy';
        end
    end

    function applyMaterial(properties)
        edDesignation.Value = properties.name;
        edA.Value = properties.A;
        slA.Value = properties.A;
        edRho.Value = properties.rho;
        edCp.Value = properties.cp;
        edTm.Value = properties.TmK;
        edK.Value = properties.k;
        edAlpha.Value = properties.k/(properties.rho*properties.cp);
    end

    function materialEdited()
        if ~strcmp(preset.Value, 'Custom')
            preset.Value = 'Custom';
            edDesignation.Value = 'Custom alloy';
        end
        edDesignation.Editable = 'on';
        customProps = readMaterial();
        refresh();
    end

    function onPreset()
        switch preset.Value
            case 'IN738'
                applyMaterial(in738);
                edDesignation.Editable = 'off';
            case 'CMSX-4'
                applyMaterial(cmsx4);
                edDesignation.Editable = 'off';
            otherwise
                applyMaterial(customProps);
                edDesignation.Editable = 'on';
        end
        refresh();
    end

    function resetDefaults()
        edP.Value = 250;
        slP.Value = 250;
        edV.Value = 800;
        slV.Value = 800;
        edT0.Value = 25;
        slT0.Value = 25;
        customProps = in738;
        customProps.name = 'Custom alloy';
        preset.Value = 'IN738';
        view(ax3, -41, 25);
        onPreset();
    end

    function refresh()
        P = edP.Value;
        v = edV.Value*1e-3;
        eta = edA.Value;
        T0 = edT0.Value;
        k = edK.Value;
        rho = edRho.Value;
        cp = edCp.Value;
        TmK = edTm.Value;
        Tm = TmK - 273.15;
        alpha = k/(rho*cp);
        Q = eta*P;
        dT = Tm - T0;
        edAlpha.Value = alpha;

        if dT <= 0
            uialert(fig, 'The liquidus temperature must exceed the initial temperature.', ...
                'Invalid temperature');
            return;
        end

        if Q == 0
            profileData = table();
            axesToClear = {ax3, axTop, axSide, axCross};
            for ii = 1:numel(axesToClear)
                cla(axesToClear{ii});
                title(axesToClear{ii}, 'No absorbed laser power');
            end
            metricValues{1}.Text = '0 W';
            for ii = 2:numel(metricValues)
                metricValues{ii}.Text = '-';
            end
            result = struct('Alloy', edDesignation.Value, 'Power_W', P, ...
                'Speed_mm_per_s', v*1e3, 'Absorptivity_fraction', eta, ...
                'Absorbed_power_W', Q, 'Diffusivity_m2_per_s', alpha, ...
                'Pool_length_um', 0, 'Pool_width_um', 0, ...
                'Pool_depth_um', 0, 'Transverse_area_um2', 0, ...
                'Depth_weighted_gradient_K_m', NaN);
            if ~isempty(interfaceFig) && isvalid(interfaceFig)
                updateProfileFigure();
            end
            return;
        end

        beta = v/(2*alpha);
        Lrear = Q/(2*pi*k*dT);
        Lfront = fzero(@(x) log(x/Lrear) + 2*beta*x, ...
            [Lrear*1e-12, Lrear]);

        radius = linspace(Lfront, Lrear, 500);
        xr = -radius - log(radius/Lrear)/beta;
        yr = sqrt(max(radius.^2 - xr.^2, 0));
        fWidth = @(rr) -(rr.^2 - (-rr - log(rr/Lrear)/beta).^2);
        [~, imax] = max(yr);
        ilo = max(1, imax - 3);
        ihi = min(numel(radius), imax + 3);
        opt = optimset('TolX', max(1e-12, 1e-9*Lrear), 'Display', 'off');
        rWide = fminbnd(fWidth, radius(ilo), radius(ihi), opt);
        halfWidth = sqrt(max(-fWidth(rWide), 0));
        xWide = -rWide - log(rWide/Lrear)/beta;
        totalLength = Lrear + Lfront;
        width = 2*halfWidth;
        depth = halfWidth;
        area = pi*halfWidth^2/2;

        rearRadius = linspace(Lrear, rWide, 1001);
        rearX = -rearRadius - log(rearRadius/Lrear)/beta;
        rearDepth = sqrt(max(rearRadius.^2 - rearX.^2, 0));
        gradientX = -dT*(rearX./rearRadius.^2 + ...
            beta*(1 + rearX./rearRadius));
        gradientZ = dT*rearDepth.*(1./rearRadius.^2 + beta./rearRadius);
        rearG = hypot(gradientX, gradientZ);
        rearV = v*abs(gradientX)./rearG;
        depthWeightedG = trapz(rearDepth, rearG)/depth;
        depthWeightedV = trapz(rearDepth, rearV)/depth;
        profileData = table(rearDepth(:)*1e6, rearX(:)*1e6, ...
            rearG(:), rearG(:)/1e3, rearV(:), rearV(:)*1e3, ...
            'VariableNames', {'Depth_um', 'Scan_position_x_um', ...
            'Gradient_K_per_m', 'Gradient_K_per_mm', ...
            'Interface_velocity_m_per_s', 'Interface_velocity_mm_per_s'});

        xAhead = max(1.25*Lfront, 0.38*Lrear);
        lateral = max(1.20*halfWidth, 0.08*Lrear);
        xv = [linspace(-1.18*Lrear, 0, 121), ...
            linspace(0, xAhead, 66)];
        xv(122) = [];
        yv = linspace(-lateral, lateral, 91);
        zv = linspace(-lateral, 0, 57);
        [X, Y, Z] = meshgrid(xv, yv, zv);
        rGrid = sqrt(X.^2 + Y.^2 + Z.^2);
        rPlot = max(rGrid, max(1e-9, 0.005*Lrear));
        temp = T0 + (Q./(2*pi*k*rPlot)).*exp(-beta*(rPlot + X));
        cap = Tm + 220;
        topT = temp(:,:,end);
        [~, iy0] = min(abs(yv));
        sideT = squeeze(temp(iy0,:,:))';

        [az, el] = view(ax3);
        cla(ax3);
        hold(ax3, 'on');
        surf(ax3, X(:,:,end)*1e3, Y(:,:,end)*1e3, ...
            zeros(size(topT)), min(topT, cap), ...
            'EdgeColor', 'none', 'FaceColor', 'interp', 'FaceAlpha', 0.72);
        iso = isosurface(X*1e3, Y*1e3, Z*1e3, temp, Tm);
        if ~isempty(iso.faces)
            patch('Parent', ax3, 'Faces', iso.faces, ...
                'Vertices', iso.vertices, 'FaceColor', accent, ...
                'FaceAlpha', 0.55, 'EdgeColor', 'none');
        end
        plot3(ax3, xr*1e3, yr*1e3, 0*xr, 'k-', 'LineWidth', 1.8);
        plot3(ax3, xr*1e3, -yr*1e3, 0*xr, 'k-', 'LineWidth', 1.8);
        plot3(ax3, rearX*1e3, zeros(size(rearX)), -rearDepth*1e3, ...
            '-', 'Color', [0.04 0.85 0.92], 'LineWidth', 2.2);
        scatter3(ax3, 0, 0, 0, 46, [0.08 0.12 0.18], 'filled');
        quiver3(ax3, 0, 0.83*lateral*1e3, 0, ...
            0.31*Lrear*1e3, 0, 0, 0, 'Color', [0.10 0.15 0.25], ...
            'LineWidth', 2, 'MaxHeadSize', 1.5);
        xlabel(ax3, 'Scan position x (mm)');
        ylabel(ax3, 'Across-track y (mm)');
        zlabel(ax3, 'Subsurface z (mm)');
        ax3.XLim = [min(xv), max(xv)]*1e3;
        ax3.YLim = [min(yv), max(yv)]*1e3;
        ax3.ZLim = [min(zv), 0.03*lateral]*1e3;
        daspect(ax3, [1 1 1]);
        view(ax3, az, el);
        colormap(ax3, turbo(256));
        clim(ax3, [T0, cap]);
        cb = colorbar(ax3);
        cb.Label.String = sprintf('Temperature (%cC)', char(176));
        grid(ax3, 'on');
        hold(ax3, 'off');

        cla(axTop);
        hold(axTop, 'on');
        surf(axTop, X(:,:,end)*1e3, Y(:,:,end)*1e3, ...
            zeros(size(topT)), min(topT, cap), ...
            'FaceColor', 'interp', 'EdgeColor', 'none');
        plot3(axTop, xr*1e3, yr*1e3, 0*xr + 0.001, ...
            'w-', 'LineWidth', 1.8);
        plot3(axTop, xr*1e3, -yr*1e3, 0*xr + 0.001, ...
            'w-', 'LineWidth', 1.8);
        plot3(axTop, [xWide xWide]*1e3, [-halfWidth halfWidth]*1e3, ...
            [0.002 0.002], 'w--', 'LineWidth', 1.2);
        plot3(axTop, 0, 0, 0.002, 'k.', 'MarkerSize', 17);
        view(axTop, 2);
        axTop.XLim = [min(xv), max(xv)]*1e3;
        axTop.YLim = [min(yv), max(yv)]*1e3;
        axTop.YDir = 'normal';
        daspect(axTop, [1 1 1]);
        xlabel(axTop, 'x (mm)');
        ylabel(axTop, 'y (mm)');
        colormap(axTop, turbo(256));
        clim(axTop, [T0, cap]);
        grid(axTop, 'on');
        hold(axTop, 'off');

        cla(axSide);
        hold(axSide, 'on');
        [XS, ZS] = meshgrid(xv*1e3, zv*1e3);
        surf(axSide, XS, ZS, zeros(size(sideT)), ...
            min(sideT, cap), 'FaceColor', 'interp', ...
            'EdgeColor', 'none');
        plot3(axSide, xr*1e3, -yr*1e3, 0*xr + 0.001, ...
            'w-', 'LineWidth', 1.8);
        plot3(axSide, rearX*1e3, -rearDepth*1e3, ...
            zeros(size(rearX)) + 0.003, '-', ...
            'Color', [0.04 0.85 0.92], 'LineWidth', 2.0);
        plot3(axSide, [xWide xWide]*1e3, [-halfWidth 0]*1e3, ...
            [0.002 0.002], 'w--', 'LineWidth', 1.2);
        view(axSide, 2);
        axSide.XLim = [min(xv), max(xv)]*1e3;
        axSide.YLim = [min(zv), 0]*1e3;
        axSide.YDir = 'normal';
        daspect(axSide, [1 1 1]);
        xlabel(axSide, 'x (mm)');
        ylabel(axSide, 'z (mm)');
        colormap(axSide, turbo(256));
        clim(axSide, [T0, cap]);
        grid(axSide, 'on');
        hold(axSide, 'off');

        um = [char(181), 'm'];
        um2 = [um, char(178)];
        theta = linspace(pi, 2*pi, 240);
        ySection = halfWidth*cos(theta)*1e3;
        zSection = halfWidth*sin(theta)*1e3;
        cla(axCross);
        hold(axCross, 'on');
        patch('Parent', axCross, 'XData', ySection, 'YData', zSection, ...
            'FaceColor', accent, 'FaceAlpha', 0.63, ...
            'EdgeColor', [0.55 0.26 0.12], 'LineWidth', 1.5);
        plot(axCross, [-halfWidth halfWidth]*1e3, [0 0], ...
            'Color', [0.35 0.39 0.46], 'LineWidth', 1.6);
        text(axCross, 0, -0.63*halfWidth*1e3, ...
            sprintf('A = %.0f %s', area*1e12, um2), ...
            'HorizontalAlignment', 'center', 'FontSize', 11, ...
            'FontWeight', 'bold', 'Color', [0.10 0.15 0.22]);
        axCross.XLim = [-1.20 1.20]*halfWidth*1e3;
        axCross.YLim = [-1.25 0.25]*halfWidth*1e3;
        axCross.YDir = 'normal';
        daspect(axCross, [1 1 1]);
        xlabel(axCross, 'Across-track y (mm)');
        ylabel(axCross, 'Depth z (mm)');
        grid(axCross, 'on');
        hold(axCross, 'off');
        pCross.Title = sprintf('TRANSVERSE SECTION  |  x = %.0f %s', xWide*1e6, um);

        Gtip = dT/Lrear;
        coolingTip = v*Gtip;
        metricValues{1}.Text = sprintf('%.1f W', Q);
        metricValues{2}.Text = sprintf('%.0f %s', totalLength*1e6, um);
        metricValues{3}.Text = sprintf('%.0f %s', width*1e6, um);
        metricValues{4}.Text = sprintf('%.0f %s', depth*1e6, um);
        metricValues{5}.Text = sprintf('%.0f %s', area*1e12, um2);
        metricValues{6}.Text = sprintf('%.2f', width/depth);
        metricValues{7}.Text = sprintf('%.3g K/mm', depthWeightedG/1e3);
        metricValues{8}.Text = sprintf('%.3g m^2/s', alpha);
        metricValues{9}.Text = sprintf('%.2g K/mm', Gtip/1e3);
        metricValues{10}.Text = sprintf('%.2g K/s', coolingTip);

        result = struct( ...
            'Alloy', edDesignation.Value, ...
            'Material_preset', preset.Value, ...
            'Power_W', P, ...
            'Speed_mm_per_s', v*1e3, ...
            'Absorptivity_fraction', eta, ...
            'Initial_temperature_C', T0, ...
            'Thermal_conductivity_W_mK', k, ...
            'Density_kg_m3', rho, ...
            'Specific_heat_J_kgK', cp, ...
            'Liquidus_temperature_K', TmK, ...
            'Liquidus_temperature_C', Tm, ...
            'Absorbed_power_W', Q, ...
            'Diffusivity_m2_per_s', alpha, ...
            'Pool_length_um', totalLength*1e6, ...
            'Pool_width_um', width*1e6, ...
            'Pool_depth_um', depth*1e6, ...
            'Width_depth_ratio', width/depth, ...
            'Transverse_area_um2', area*1e12, ...
            'Transverse_area_mm2', area*1e6, ...
            'Section_position_x_um', xWide*1e6, ...
            'Rear_extent_um', Lrear*1e6, ...
            'Ahead_extent_um', Lfront*1e6, ...
            'Trailing_gradient_K_m', Gtip, ...
            'Depth_weighted_gradient_K_m', depthWeightedG, ...
            'Depth_weighted_gradient_K_mm', depthWeightedG/1e3, ...
            'Depth_weighted_interface_velocity_m_s', depthWeightedV, ...
            'Rear_interface_gradient_min_K_m', min(rearG), ...
            'Rear_interface_gradient_max_K_m', max(rearG), ...
            'Trailing_cooling_rate_K_s', coolingTip);

        if ~isempty(interfaceFig) && isvalid(interfaceFig)
            updateProfileFigure();
        end
    end

    function showProfile()
        if isempty(profileData) || height(profileData) == 0
            uialert(fig, 'There is no solidification profile to display.', ...
                'No interface profile');
            return;
        end
        if isempty(interfaceFig) || ~isvalid(interfaceFig)
            interfaceFig = uifigure('Name', 'Rear solidification interface: G and V', ...
                'Position', [160 110 870 680], 'Color', bg);
            panelGrid = uigridlayout(interfaceFig, [2 1]);
            panelGrid.RowHeight = {'1x', '1x'};
            panelGrid.ColumnWidth = {'1x'};
            panelGrid.Padding = [28 16 20 18];
            panelGrid.RowSpacing = 18;
            axGradient = uiaxes(panelGrid);
            axGradient.Layout.Row = 1;
            axVelocity = uiaxes(panelGrid);
            axVelocity.Layout.Row = 2;
        end
        updateProfileFigure();
        interfaceFig.Visible = 'on';
    end

    function updateProfileFigure()
        if isempty(interfaceFig) || ~isvalid(interfaceFig)
            return;
        end
        cla(axGradient);
        cla(axVelocity);
        if isempty(profileData) || height(profileData) == 0
            title(axGradient, 'No melted interface');
            title(axVelocity, 'No melted interface');
            return;
        end

        hold(axGradient, 'on');
        plot(axGradient, profileData.Gradient_K_per_mm, profileData.Depth_um, ...
            'LineWidth', 2.3, 'Color', [0.10 0.33 0.68]);
        plot(axGradient, ...
            [result.Depth_weighted_gradient_K_mm result.Depth_weighted_gradient_K_mm], ...
            [0 max(profileData.Depth_um)], '--', 'LineWidth', 1.8, ...
            'Color', [0.86 0.36 0.12]);
        xlabel(axGradient, 'Thermal gradient, G (K/mm)');
        ylabel(axGradient, 'Depth below surface (um)');
        title(axGradient, 'Rear solidification boundary: thermal gradient');
        legend(axGradient, {'Local G', 'Depth-averaged G'}, 'Location', 'best');
        axGradient.YDir = 'reverse';
        grid(axGradient, 'on');
        hold(axGradient, 'off');

        plot(axVelocity, profileData.Interface_velocity_mm_per_s, ...
            profileData.Depth_um, 'LineWidth', 2.3, ...
            'Color', [0.16 0.55 0.39]);
        xlabel(axVelocity, 'Normal interface velocity, V (mm/s)');
        ylabel(axVelocity, 'Depth below surface (um)');
        title(axVelocity, 'Rear solidification boundary: normal velocity');
        axVelocity.YDir = 'reverse';
        grid(axVelocity, 'on');
    end

    function saveProfileCsv()
        if isempty(profileData) || height(profileData) == 0
            uialert(fig, 'There is no solidification profile to export.', ...
                'No interface profile');
            return;
        end
        [fileName, folder] = uiputfile('*.csv', ...
            'Save rear-interface G and V data', 'Rosenthal_rear_interface_GV.csv');
        if isequal(fileName, 0)
            return;
        end
        try
            writetable(profileData, fullfile(folder, fileName));
        catch ME
            uialert(fig, ME.message, 'Could not export interface CSV');
        end
    end

    function savePlot(ax, suggestedName)
        [fileName, folder] = uiputfile('*.png', ...
            'Save MATLAB plot', suggestedName);
        if isequal(fileName, 0)
            return;
        end
        try
            exportgraphics(ax, fullfile(folder, fileName), 'Resolution', 300);
        catch ME
            uialert(fig, ME.message, 'Could not export PNG');
        end
    end

    function saveCsv()
        [fileName, folder] = uiputfile('*.csv', ...
            'Save parameters and melt-pool estimates', ...
            'Rosenthal3D_parameters.csv');
        if isequal(fileName, 0)
            return;
        end
        try
            writetable(struct2table(result), fullfile(folder, fileName));
        catch ME
            uialert(fig, ME.message, 'Could not export CSV');
        end
    end
end
