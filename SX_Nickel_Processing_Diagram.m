clear; clc;

xlsxName = 'Normalised Calculations.xlsx';
sheetName = 'Sheet1';
useLogX = true;
exportFigures = false;
startSuccessOnly = false;
showOverlapCounts = true;
showBeamLabels = false;
yRange = [0.1 10];
xRangeLog = [1 100];
overlapTolerance = 5e-4;

folder = fileparts(mfilename('fullpath'));
if isempty(folder), folder = pwd; end
file = fullfile(folder,xlsxName);
if ~isfile(file)
    [fn,fp] = uigetfile('*.xlsx','Select your processing data workbook');
    if isequal(fn,0), return; end
    file = fullfile(fp,fn);
end
C = readcell(file,'Sheet',sheetName);
R=struct('E',findRow(C,"Normalised energy input E*"),...
    'H',findRow(C,"Inverse normalised hatch spacing 1/h*"),...
    'E0',findRow(C,"Normalised equivalent energy density E0*"),...
    'method',findRow(C,"Manufacturing method"),...
    'outcome',findRow(C,"SX outcome"),...
    'classification',findRow(C,"SX classification"),...
    'alloy',findRow(C,"Alloy"),...
    'designation',findRow(C,"Alloy designation"),...
    'profile',findRow(C,"Beam intensity profile"),...
    'q',findRow(C,"Beam power (q)"),...
    'v',findRow(C,"Scanning speed (v)"),...
    'l',findRow(C,"Layer thickness (l)"),...
    'r',findRow(C,"Beam radius (rB)"),...
    'T0',findRow(C,"Initial powder-bed temperature (T0)"),...
    'A',findRow(C,"Absorptivity (A)"),...
    'rho',findRow(C,"Density (p)"),...
    'Cp',findRow(C,"Specific heat capacity (Cp)"),...
    'Tm',findRow(C,"Melting temperature / liquidus (Tm)"));
headerRow=findRow(C,"Parameter");
ids = strings(size(C,2)-3,1);
for k=4:size(C,2), ids(k-3)=asText(C{headerRow,k}); end
isExperiment = ids~="";
cols = find(isExperiment)+3;
if isempty(cols), error('No experiment headers found in the Parameter row.'); end
n = numel(cols);
ID = ids(isExperiment);
E = nan(n,1); H = E; E0 = E;
Alloy = strings(n,1); Method = Alloy; Outcome = Alloy;
Profile = Alloy; RawAlloy = Alloy; RawClass = Alloy; RawProfile = Alloy;
Status = zeros(n,1);
for k=1:n
    j=cols(k);
    E(k)=asNumber(C{R.E,j});
    H(k)=asNumber(C{R.H,j});
    E0(k)=asNumber(C{R.E0,j});
    Method(k)=asText(C{R.method,j});
    Outcome(k)=asText(C{R.outcome,j});
    RawAlloy(k)=asText(C{R.alloy,j});
    if RawAlloy(k)=="", RawAlloy(k)=asText(C{R.designation,j}); end
    Alloy(k)=RawAlloy(k);
    if any(strcmpi(Alloy(k),["Pure nickel","Pure Ni","Pure nickel (Ni)"]))
        Alloy(k)="Pure Ni";
    end
    RawClass(k)=asText(C{R.classification,j});
    Status(k)=classifyOutcome(RawClass(k));
    RawProfile(k)=asText(C{R.profile,j});
    Profile(k)=normaliseProfile(RawProfile(k));
end
valid=isfinite(E)&E>0&isfinite(H)&H>0&isfinite(E0)&E0>0;
if any(~valid)
    fprintf('Skipped invalid coordinates: %s\n',strjoin(cellstr(ID(~valid)),', '));
end
if ~any(valid), error('No valid positive processing coordinates found.'); end
if any(abs(E0(valid)-E(valid).*H(valid)) > 1e-6*max(1,E0(valid)))
    warning('Some E0* values do not equal E* times 1/h*. Check the workbook.');
end
if any(Status==4)
    warning('Unrecognised SX classification is shown in grey; check the classification row.');
end
isEB=contains(upper(Method),'EB')|contains(upper(Method),'SEBM')|contains(upper(Method),'EBSM');
isLP=contains(upper(Method),'LPBF')|contains(upper(Method),'LP-PBF');
if any(~isEB&~isLP)
    warning('Some manufacturing methods are unrecognised; shown hollow.');
end
AlloyNames=unique(Alloy(valid),'stable');
preferred=["IN738LC";"IN738";"DD432";"CMSX-4";"IN718";"Confidential Ni-Co-Cr-Mo-Al-Ti-B";"Pure Ni";"Ni-8Al"];
AlloyNames=[preferred(ismember(preferred,AlloyNames)); setdiff(AlloyNames,preferred,'stable')];
baseSymbols={'o','s','d','^','v','p','h','>','<','x'};
[known,idx]=ismember(AlloyNames,preferred);
symbols=cell(1,numel(AlloyNames));
for k=find(known(:))', symbols{k}=baseSymbols{idx(k)}; end
extra=find(~known);
if numel(extra)>numel(baseSymbols)-numel(preferred), error('Add more marker shapes.'); end
for k=1:numel(extra), symbols{extra(k)}=baseSymbols{numel(preferred)+k}; end
if numel(AlloyNames)>numel(symbols)
    error('Add more marker shapes in the symbols list.');
end
MarkerIndex=zeros(n,1);
for k=1:numel(AlloyNames), MarkerIndex(Alloy==AlloyNames(k))=k; end
palette=[0.10 0.55 0.35; 0.91 0.48 0.08; 0.77 0.16 0.20; 0.50 0.50 0.50];
statusNames=["SX region achieved";"Near-SX / promising";"Unsuccessful / non-SX";"Unclassified"];
fprintf('\nWorkbook: %s\n',file);
fprintf('%d experimental columns; %d valid coordinates.\n',n,nnz(valid));
for k=1:4
    fprintf('%s: %d\n',char(statusNames(k)),nnz(valid&Status==k));
end
fprintf('Min/Max headers are calculated bounds, not independent experiments.\n');
profiles=unique(Profile(valid),'stable');
for k=1:numel(profiles)
    fprintf('Beam profile %s: %d\n',char(profiles(k)),nnz(valid & Profile==profiles(k)));
end

T=table(ID,E,H,E0,Alloy,RawAlloy,Method,Outcome,RawClass,statusNames(Status),Profile,RawProfile,valid,...
    'VariableNames',{'Experiment','E_star','Inverse_h_star','E0_star','Alloy','Original_alloy',...
    'Method','Outcome','Original_classification','Classification','Beam_profile','Original_beam_profile','Valid'});
outFolder=fullfile(fileparts(file),'SX_Nickel_Processing_Diagram_outputs');
if exportFigures && ~isfolder(outFolder), mkdir(outFolder); end
if useLogX
    xr=xRangeLog;
else
    xr=[0 100];
end
args={E,H,valid,ID,Alloy,Method,Outcome,Status,isLP,MarkerIndex,...
    AlloyNames,symbols,palette,statusNames,xr,yRange,useLogX,...
    showOverlapCounts,overlapTolerance,Profile,showBeamLabels};

if exportFigures
    for successOnly=[false true]
        staticFig=makeMap(args{:},[],successOnly,false);
        if successOnly, name='SX_Nickel_Processing_Diagram_successful_only';
        else, name='SX_Nickel_Processing_Diagram_all_outcomes'; end
        saveMap(staticFig,outFolder,name);
        close(staticFig);
    end
    writetable(T,fullfile(outFolder,'plotted_data.csv'));
    fprintf('\nFiles exported to %s\n',outFolder);
end
launchCCD(args,C,cols,ID,R,startSuccessOnly,outFolder,file);

function fig=makeMap(x,y,valid,ID,Alloy,Method,Outcome,Status,isLP,mi,...
    names,symbols,palette,statusNames,xr,yr,logX,showCounts,tol,Profile,showProfiles,fig,successOnly,interactive)
    allValid=valid;
    if successOnly, valid=valid & Status==1; end
    if isempty(fig)
        fig=figure('Units','pixels','Position',[80 70 1350 860]);
    else
        datacursormode(fig,'off');
        clf(fig,'reset');
    end
    set(fig,'Color','w','Name','SX Nickel Processing Diagram',...
        'NumberTitle','off','Units','pixels');
    ax=axes('Parent',fig,'Position',[.10 .19 .65 .66]);
    hold(ax,'on'); box(ax,'on');
    set(ax,'YScale','log','YLim',yr,'XLim',xr,'FontName','Times New Roman',...
        'FontSize',13,'LineWidth',1,'TickDir','out','Layer','top',...
        'XColor',[.18 .18 .18],'YColor',[.18 .18 .18],...
        'GridColor',[.82 .85 .88],'GridAlpha',.55,'XGrid','on','YGrid','on',...
        'YTick',[.1 .2 .5 1 2 5 10],'YTickLabel',{'0.1','0.2','0.5','1','2','5','10'},...
        'YMinorTick','on','YMinorGrid','on','XMinorGrid','on',...
        'MinorGridLineStyle',':','MinorGridColor',[.55 .55 .55],'MinorGridAlpha',.35);
    if logX
        set(ax,'XScale','log','XLim',xr,'XTick',[1 2 5 10 20 50 100],...
            'XTickLabel',{'1','2','5','10','20','50','100'},'XMinorTick','on');
    else
        set(ax,'XScale','linear','XTick',0:10:100);
    end
    xlabel(ax,'Normalised energy input, $E^*=Aq/[2vlr_B\rho C_p(T_m-T_0)]$',...
        'Interpreter','latex','FontSize',15);
    if successOnly, titleText='Confirmed SX regions only';
    else, titleText='All SX outcomes'; end
    title(ax,{'SX Nickel Processing Diagram',titleText},...
        'FontWeight','normal','FontSize',15);
    levels=[1 2 4 8 16 32 64 128];
    for c=levels
        lo=max(xr(1),c/yr(2)); hi=min(xr(2),c/yr(1));
        if hi<=lo, continue; end
        xx=logspace(log10(lo),log10(hi),300);
        plot(ax,xx,c./xx,'--','Color',[.48 .51 .55],'LineWidth',.9,...
            'HandleVisibility','off','HitTest','off');
        if c<=8, yl=.14; else, yl=7.5; end
        xl=c/yl;
        if xl>=xr(1)&&xl<=xr(2)
            text(ax,xl,yl,sprintf('$E_0^*=%g$',c),'Interpreter','latex',...
                'HorizontalAlignment','center','FontSize',11,...
                'Color',[.32 .35 .39],'BackgroundColor','w','Clipping','on');
        end
    end
    ylabel(ax,'Inverse normalised hatch spacing, $1/h^*=r_B/h$',...
        'Interpreter','latex','FontSize',15);
    inside=valid&x>=xr(1)&x<=xr(2)&y>=yr(1)&y<=yr(2);
    if any(valid&~inside), warning('%d valid rows outside this map''s axis limits.',nnz(valid&~inside)); end
    remaining=find(inside);
    while ~isempty(remaining)
        k=remaining(1);
        mask=abs(log(x(remaining)./x(k)))<=tol & ...
             abs(log(y(remaining)./y(k)))<=tol;
        g=remaining(mask); remaining=remaining(~mask);
        styles=unique([Status(g) mi(g) double(isLP(g))],'rows');
        styles=sortrows(styles,-1);
        ns=size(styles,1);
        for m=1:ns
            st=styles(m,1); mk=styles(m,2); lp=logical(styles(m,3));
            jj=g(Status(g)==st & mi(g)==mk & isLP(g)==lp);
            if ns==1, sz=8.5; else, sz=8+3*(ns-m); end
            if lp, fc=palette(st,:); ec=[.18 .18 .18]; lw=.9;
            else, fc='none'; ec=palette(st,:); lw=1.8; end
            for ii=jj(:)'
                h=plot(ax,x(ii),y(ii),'LineStyle','none','Marker',symbols{mk},...
                    'MarkerSize',sz,'MarkerFaceColor',fc,'MarkerEdgeColor',ec,...
                    'LineWidth',lw);
                h.UserData=struct('IDs',ID(g),'Alloy',Alloy(g),'Method',Method(g),...
                    'Outcome',Outcome(g),'Profile',Profile(g));
            end
        end
        markerLabel="";
        if showCounts&&numel(g)>1, markerLabel=string(numel(g)); end
        if showProfiles
            codes=unique(profileCode(Profile(g)),'stable');
            if markerLabel~="", markerLabel=markerLabel+" / "; end
            markerLabel=markerLabel+strjoin(codes,"+");
        end
        if markerLabel~=""
            tx=x(k);
            text(ax,tx,y(k)*1.12,char(markerLabel),...
                'Color',[.28 .32 .37],'FontSize',10,'FontWeight','bold',...
                'VerticalAlignment','bottom','HorizontalAlignment','center','Clipping','on');
        end
    end
    key=axes('Parent',fig,'Position',[.785 .19 .21 .66],...
        'XLim',[0 1],'YLim',[0 1],'Visible','off');
    hold(key,'on');
    visibleAlloys=find(arrayfun(@(k)any(inside & mi==k),1:numel(names)));
    visibleStatus=find(arrayfun(@(k)any(inside & Status==k),1:4));
    ty=.97; step=min(.065,.66/(numel(visibleAlloys)+numel(visibleStatus)+2));
    text(key,0,ty,'ALLOY / SYMBOL','FontSize',11,'FontWeight','bold');
    ty=ty-.065;
    for k=visibleAlloys(:)'
        plot(key,.09,ty,'LineStyle','none','Marker',symbols{k},'MarkerSize',8,...
            'MarkerEdgeColor',[.18 .22 .27],'MarkerFaceColor','none','LineWidth',1.3);
        if startsWith(names(k),'Confidential'), nameLabel='Confidential Ni alloy'; else, nameLabel=char(names(k)); end
        text(key,.18,ty,nameLabel,'FontSize',10.5,'Interpreter','none');
        ty=ty-step;
    end
    ty=ty-.018;
    plot(key,[0 1],[ty ty],'-','Color',[.84 .86 .88],'HitTest','off');
    ty=ty-.054;
    text(key,0,ty,'SX OUTCOME / COLOUR','FontSize',11,'FontWeight','bold');
    ty=ty-.067;
    for k=visibleStatus(:)'
        plot(key,.09,ty,'o','MarkerSize',8,'MarkerFaceColor',palette(k,:),...
            'MarkerEdgeColor',[.18 .18 .18]);
        text(key,.18,ty,char(statusNames(k)),'FontSize',10.5);
        ty=ty-step;
    end
    ty=ty-.018;
    plot(key,[0 1],[ty ty],'-','Color',[.84 .86 .88],'HitTest','off');
    ty=ty-.054;
    text(key,0,ty,'METHOD / FILL','FontSize',11,'FontWeight','bold');
    ty=ty-.065;
    plot(key,.09,ty,'o','MarkerSize',8,'MarkerFaceColor',[.25 .29 .34],...
        'MarkerEdgeColor',[.18 .18 .18]);
    text(key,.18,ty,'LPBF (filled)','FontSize',10.5); ty=ty-step;
    plot(key,.09,ty,'o','MarkerSize',8,'MarkerFaceColor','none',...
        'MarkerEdgeColor',[.25 .29 .34],'LineWidth',1.6);
    text(key,.18,ty,'EB-PBF (hollow)','FontSize',10.5);
    if showProfiles
        annotation(fig,'textbox',[.10 .055 .88 .027],'String',...
            'Beam labels: G = Gaussian; F = flat-top; R = ring; NR = not reported; O = other.',...
            'EdgeColor','none','FontSize',9,'Color',[.33 .37 .42],'Interpreter','none');
    end
    annotation(fig,'textbox',[.10 .005 .88 .05],'String',...
        sprintf(['%d plotted spreadsheet columns; %d SX, %d near-SX, %d unsuccessful, %d unclassified.\n' ...
        'Numbers mark overlapping/near-coincident columns. Min/Max bounds are not independent tests. Green may retain a polycrystalline shell.'],...
        nnz(inside),nnz(inside&Status==1),nnz(inside&Status==2),nnz(inside&Status==3),nnz(inside&Status==4)),...
        'EdgeColor','none','FontSize',9,'Color',[.33 .37 .42],'Interpreter','none',...
        'FitBoxToText','off');
    datacursormode(fig,'off');
    dcm=datacursormode(fig);
    set(dcm,'UpdateFcn',@pointInfo);
    if interactive
        uicontrol(fig,'Style','checkbox','Units','normalized',...
            'Position',[.785 .925 .21 .04],'BackgroundColor','w',...
            'String','Show successful SX only','FontSize',11,...
            'Value',double(successOnly),'Callback',@(src,~)makeMap(x,y,allValid,ID,Alloy,Method,Outcome,Status,isLP,mi,...
            names,symbols,palette,statusNames,xr,yr,logX,showCounts,tol,Profile,showProfiles,fig,logical(get(src,'Value')),true));
    end
    set(fig,'CurrentAxes',ax);
end

function txt=pointInfo(~,event)
    p=get(event,'Position'); h=get(event,'Target');
    txt={sprintf('X: %.7g',p(1)),sprintf('1/h*: %.7g',p(2))};
    u=h.UserData;
    if isstruct(u)&&isfield(u,'DoERows')
        d=u.DoERows;
        txt{end+1}=sprintf('Proposed %s | %s',char(d.Point_type(1)),strjoin(cellstr(d.Design_ID),', '));
        txt{end+1}=sprintf('Run order: %s',num2str(d.Run'));
        txt{end+1}=sprintf('Power %.4g W | Speed %.4g mm/s | Hatch %.4g um',d.Power_W(1),d.Speed_mm_s(1),d.Hatch_um(1));
        txt{end+1}=char(d.Control_mode(1));
        txt{end+1}=char(d.Limit_check(1));
        return;
    end
    if isstruct(u)&&isfield(u,'IDs')
        for i=1:numel(u.IDs)
            txt{end+1}=sprintf('%s | %s | %s',char(u.IDs(i)),char(u.Alloy(i)),char(u.Method(i)));
            txt{end+1}=sprintf('Beam profile: %s',char(u.Profile(i)));
            txt{end+1}=char(u.Outcome(i));
        end
    end
end

function saveMap(fig,folder,name)
    drawnow;
    savefig(fig,fullfile(folder,[name '.fig']));
    try
        exportgraphics(fig,fullfile(folder,[name '.png']),'Resolution',600);
        exportgraphics(fig,fullfile(folder,[name '.pdf']),'ContentType','vector');
    catch
        print(fig,fullfile(folder,[name '.png']),'-dpng','-r600');
        print(fig,fullfile(folder,[name '.pdf']),'-dpdf','-painters','-bestfit');
    end
end
function t=asText(v)
    if ischar(v)||isstring(v)
        t=string(v);
        if ismissing(t), t=""; end
        t=strtrim(t);
    else
        t="";
    end
end
function v=asNumber(c)
    if isnumeric(c)&&isscalar(c), v=double(c);
    elseif ischar(c)||isstring(c), v=str2double(string(c));
    else, v=NaN; end
end
function row=findRow(C,label)
    keys=strings(size(C,1),1);
    for k=1:size(C,1), keys(k)=asText(C{k,1}); end
    row=find(strcmpi(keys,label));
    if numel(row)~=1, error('Expected exactly one row labelled "%s".',char(label)); end
end

function st=classifyOutcome(classification)
    c=lower(strtrim(classification));
    if startsWith(c,"green"), st=1;
    elseif startsWith(c,"orange"), st=2;
    elseif startsWith(c,"red"), st=3;
    else, st=4; end
end

function p=normaliseProfile(raw)
    c=lower(strtrim(raw));
    if c=="" || any(c==["nr","n/r","not reported","unknown","not specified"])
        p="Not reported";
    elseif contains(c,"gaussian"), p="Gaussian";
    elseif contains(c,"flat-top") || contains(c,"flat top") || contains(c,"top-hat") || contains(c,"tophat"), p="Flat-top";
    elseif contains(c,"ring") || contains(c,"annular"), p=raw;
    else, p=raw; end
end

function c=profileCode(p)
    c=repmat("O",size(p));
    c(p=="Gaussian")="G"; c(p=="Flat-top")="F";
    c(p=="Not reported")="NR";
    c(contains(lower(p),"ring") | contains(lower(p),"annular"))="R";
end

function launchCCD(args, C, cols, IDs, R, startSuccessOnly, outFolder, sourceFile)
    ref=find(args{3}&args{9},1);
    if isempty(ref), ref=find(args{3},1); end
    j=cols(ref);
    props=struct('alloy',char(args{5}(ref)),...
        'profile','Not specified for intended machine; confirm',...
        'strategy','Not specified for intended machine; confirm',...
        'mode',"Fixed speed",'q',asNumber(C{R.q,j}),...
        'v',asNumber(C{R.v,j}),'l',asNumber(C{R.l,j}),'r',asNumber(C{R.r,j}),...
        'T0',asNumber(C{R.T0,j}),'A',asNumber(C{R.A,j}),...
        'rho',asNumber(C{R.rho,j}),'Cp',asNumber(C{R.Cp,j}),...
        'Tm',asNumber(C{R.Tm,j}),'source',char(IDs(ref)),...
        'qmin',NaN,'qmax',NaN,'hmin',NaN,'hmax',NaN,'vmin',NaN,'vmax',NaN);
    map=[]; D=table();
    ctrl=figure('Name','SX Nickel Processing Diagram | CCD designer','NumberTitle','off',...
        'MenuBar','none','ToolBar','none','Color','w','Units','pixels',...
        'Position',[45 45 760 835],'CloseRequestFcn',@hideDesigner);
    label([.04 .94 .92 .045],'Central composite design (CCD)',15,true);
    offsetHelp=label([.04 .897 .55 .035],'Offsets are +/- log10 half-ranges.',10,false);
    lockOffsets=uicontrol(ctrl,'Style','checkbox','Units','normalized',...
        'Position',[.60 .897 .36 .035],'String','Lock equal offsets','Value',0,...
        'BackgroundColor','w','FontSize',10,'Callback',@lockChanged);
    lastCoding=1;
    label([.04 .858 .42 .029],'Normalised energy input E*',11,true);
    label([.49 .858 .46 .029],'Inverse hatch spacing H = 1/h*',11,true);
    label([.04 .823 .10 .03],'Centre',10,false); label([.26 .823 .10 .03],'Offset',10,false);
    label([.49 .823 .10 .03],'Centre',10,false); label([.71 .823 .10 .03],'Offset',10,false);
    eCentre=editbox([.12 .822 .13 .035],num2str(sqrt(7*16),16));
    eOffset=editbox([.34 .822 .13 .035],num2str(log10(16/7)/2,16));
    hCentre=editbox([.57 .822 .13 .035],num2str(sqrt(3),16));
    hOffset=editbox([.79 .822 .16 .035],num2str(log10(3)/2,16));
    set(eCentre,'Callback',@applyDesign); set(hCentre,'Callback',@applyDesign);
    set(eOffset,'Callback',@applyDesign); set(hOffset,'Callback',@applyDesign);
    label([.04 .778 .29 .03],'CCD type',11,true);
    kind=uicontrol(ctrl,'Style','popupmenu','Units','normalized','Position',[.04 .74 .44 .04],...
        'String',{'Face-centred (alpha = 1)','Rotatable (alpha = sqrt(2))'},'Value',2,'FontSize',11,...
        'Callback',@applyDesign);
    label([.49 .778 .46 .03],'Factor coding',11,true);
    coding=uicontrol(ctrl,'Style','popupmenu','Units','normalized','Position',[.49 .74 .46 .04],...
        'String',{'Logarithmic (log10 E*, log10 H)','Linear (E*, H)'},'FontSize',11,...
        'Callback',@codingChanged);
    label([.04 .697 .30 .03],'Centre replicates',11,false);
    centres=editbox([.34 .697 .10 .037],'5');
    label([.49 .697 .29 .03],'Randomisation seed',11,false);
    seed=editbox([.80 .697 .15 .037],'42');
    label([.04 .65 .17 .032],'Hold constant',10,true);
    controlMode=uicontrol(ctrl,'Style','popupmenu','Units','normalized',...
        'Position',[.21 .649 .26 .038],'String',{'Scanning speed','Beam power'},...
        'Value',1,'FontSize',10,'Callback',@modeChanged);
    label([.49 .65 .11 .032],'v (mm/s)',10,false);
    fixedSpeed=editbox([.60 .649 .12 .037],num2str(props.v,12));
    label([.74 .65 .09 .032],'q (W)',10,false);
    fixedPower=editbox([.83 .649 .12 .037],num2str(props.q,12));
    set(fixedSpeed,'Callback',@applyDesign);
    set(fixedPower,'Callback',@applyDesign,'Enable','off');
    successful=uicontrol(ctrl,'Style','checkbox','Units','normalized','Position',[.04 .60 .47 .037],...
        'String','Show successful SX only (literature)','Value',double(startSuccessOnly),...
        'BackgroundColor','w','FontSize',10,'Callback',@drawFilteredMap);
    overlay=uicontrol(ctrl,'Style','checkbox','Units','normalized','Position',[.52 .60 .43 .037],...
        'String','Show proposed DoE','Value',1,'BackgroundColor','w','FontSize',10,'Callback',@drawFilteredMap);
    label([.04 .561 .29 .03],'Literature method',10,false);
    methodFilter=uicontrol(ctrl,'Style','popupmenu','Units','normalized','Position',[.34 .56 .61 .035],...
        'String',{'All methods','LPBF only','EB-PBF / SEBM only'},'FontSize',10,'Callback',@drawFilteredMap);
    label([.04 .518 .29 .03],'Literature material',10,false);
    materials=[{'All materials'};cellstr(args{11}(:))];
    alloyFilter=uicontrol(ctrl,'Style','popupmenu','Units','normalized','Position',[.34 .517 .61 .037],...
        'String',materials,'FontSize',10,'Callback',@drawFilteredMap);
    label([.04 .475 .23 .03],'Beam profile',10,false);
    profileNames=unique(args{20}(args{3}),'stable');
    profileFilter=uicontrol(ctrl,'Style','popupmenu','Units','normalized',...
        'Position',[.26 .474 .39 .037],'String',[{'All profiles'};cellstr(profileNames(:))],...
        'FontSize',10,'Callback',@drawFilteredMap);
    profileLabels=uicontrol(ctrl,'Style','checkbox','Units','normalized',...
        'Position',[.67 .474 .29 .037],'String','Show beam labels',...
        'Value',double(args{21}),'BackgroundColor','w','FontSize',10,'Callback',@drawFilteredMap);
    propText=label([.04 .401 .92 .066],'',10,false);
    uicontrol(ctrl,'Style','pushbutton','Units','normalized','Position',[.04 .351 .44 .045],...
        'String','Edit material / machine inputs...','FontSize',11,'Callback',@editInputs);
    uicontrol(ctrl,'Style','pushbutton','Units','normalized','Position',[.51 .351 .44 .045],...
        'String','Update CCD and diagram','FontSize',11,'FontWeight','bold','Callback',@applyDesign);
    statusText=label([.04 .253 .92 .093],'',10,false);
    tab=uitable(ctrl,'Units','normalized','Position',[.04 .092 .92 .155],...
        'ColumnName',{'Run','ID','Type','E*','H','Power W','Speed mm/s','Hatch um','Limits'},...
        'ColumnWidth',{40 55 65 55 50 75 90 70 145},'RowName',[],...
        'FontSize',10,'ColumnEditable',false(1,9));
    uicontrol(ctrl,'Style','pushbutton','Units','normalized','Position',[.04 .024 .44 .052],...
        'String','Export DoE table (Excel + CSV)','FontSize',11,'Callback',@exportTable);
    uicontrol(ctrl,'Style','pushbutton','Units','normalized','Position',[.51 .024 .44 .052],...
        'String','Export current diagram (PNG/PDF/FIG)','FontSize',11,'Callback',@exportPlot);
    if ~refresh(), drawFilteredMap(); end
    if isgraphics(ctrl), figure(ctrl); end

    function h=label(pos,txt,fs,bold)
        weight='normal'; if bold, weight='bold'; end
        h=uicontrol(ctrl,'Style','text','Units','normalized','Position',pos,...
            'String',txt,'HorizontalAlignment','left','BackgroundColor','w',...
            'FontSize',fs,'FontWeight',weight);
    end
    function h=editbox(pos,txt)
        h=uicontrol(ctrl,'Style','edit','Units','normalized','Position',pos,...
            'String',txt,'BackgroundColor','w','FontSize',11);
    end
    function syncOffsets()
        if get(lockOffsets,'Value')
            set(hOffset,'String',get(eOffset,'String'),'Enable','off');
        else
            set(hOffset,'Enable','on');
        end
    end
    function lockChanged(varargin)
        syncOffsets();
        applyDesign();
    end
    function [bounds,centre,offset]=factorBounds(logCoding)
        centre=[str2double(get(eCentre,'String'));str2double(get(hCentre,'String'))];
        offset=[str2double(get(eOffset,'String'));str2double(get(hOffset,'String'))];
        if get(lockOffsets,'Value'), offset(2)=offset(1); end
        if any(~isfinite([centre;offset])) || any([centre;offset]<=0)
            error('Both centre coordinates and offsets must be positive and finite.');
        end
        if logCoding
            bounds=10.^[log10(centre)-offset,log10(centre)+offset];
        else
            bounds=[centre-offset,centre+offset];
        end
        if any(~isfinite(bounds(:))) || any(bounds(:)<=0) || any(bounds(:,2)<=bounds(:,1))
            error('Reduce the offsets: factorial limits must be positive, finite and distinct.');
        end
    end
    function codingChanged(varargin)
        newCoding=get(coding,'Value');
        if newCoding==lastCoding, applyDesign(); return; end
        try
            [bounds,~,~]=factorBounds(lastCoding==1);
            if newCoding==1
                b=log10(bounds);
                c=10.^mean(b,2);
            else
                b=bounds;
                c=mean(b,2);
            end
            d=(b(:,2)-b(:,1))/2;
            if any(~isfinite([c;d])) || any([c;d]<=0)
                error('Could not convert the current centre and offsets.');
            end
        catch ME
            set(coding,'Value',lastCoding);
            errordlg(ME.message,'Coding not changed','modal');
            return;
        end
        set(eCentre,'String',num2str(c(1),16)); set(hCentre,'String',num2str(c(2),16));
        set(eOffset,'String',num2str(d(1),16)); set(hOffset,'String',num2str(d(2),16));
        if get(lockOffsets,'Value') && abs(d(1)-d(2))>1e-12*max(d)
            set(lockOffsets,'Value',0);
        end
        lastCoding=newCoding;
        if newCoding==1
            set(offsetHelp,'String','Offsets are +/- log10 half-ranges.');
        else
            set(offsetHelp,'String','Offsets are +/- linear half-ranges.');
        end
        syncOffsets();
        applyDesign();
    end
    function modeChanged(varargin)
        if get(controlMode,'Value')==1
            set(fixedSpeed,'Enable','on');
            set(fixedPower,'Enable','off');
        else
            set(fixedSpeed,'Enable','off');
            set(fixedPower,'Enable','on');
        end
        applyDesign();
    end
    function applyDesign(varargin)
        [ok,reason]=refresh();
        if ~ok
            errordlg(reason,'CCD not updated','modal');
        end
    end
    function [ok,reason]=refresh(varargin)
        ok=false; reason='';
        try
            syncOffsets();
            logCoding=get(coding,'Value')==1;
            [bounds,centreValues,offsetValues]=factorBounds(logCoding);
            nc=str2double(get(centres,'String')); rs=str2double(get(seed,'String'));
            if ~isfinite(nc)||nc~=fix(nc)||nc<1||nc>50
                error('Centre replicates must be an integer from 1 to 50.');
            end
            if ~isfinite(rs)||rs~=fix(rs)||rs<0||rs>2^32-1
                error('Randomisation seed must be an integer between 0 and 4294967295.');
            end
            a=1; if get(kind,'Value')==2, a=sqrt(2); end
            trial=props;
            if get(controlMode,'Value')==1
                trial.mode="Fixed speed";
                trial.v=str2double(get(fixedSpeed,'String'));
            else
                trial.mode="Fixed power";
                trial.q=str2double(get(fixedPower,'String'));
            end
            newD=buildCCD(bounds,nc,a,logCoding,rs,trial);
            newD.Centre_E_star=repmat(centreValues(1),height(newD),1);
            newD.Centre_inverse_h_star=repmat(centreValues(2),height(newD),1);
            newD.Offset_E=repmat(offsetValues(1),height(newD),1);
            newD.Offset_H=repmat(offsetValues(2),height(newD),1);
            newD.Equal_offsets_locked=repmat(logical(get(lockOffsets,'Value')),height(newD),1);
            if any(newD.E_star<args{15}(1)*(1-1e-10)|newD.E_star>args{15}(2)*(1+1e-10)|...
                   newD.Inverse_h_star<args{16}(1)*(1-1e-10)|newD.Inverse_h_star>args{16}(2)*(1+1e-10))
                error(['Proposed E* range %.4g to %.4g; H range %.4g to %.4g. ' ...
                    'Axial points must fit E* limits %.4g to %.4g and H limits %.4g to %.4g. ' ...
                    'Reduce the offsets or move the centre, then select Update CCD and diagram.'],...
                    min(newD.E_star),max(newD.E_star),min(newD.Inverse_h_star),max(newD.Inverse_h_star),...
                    args{15}(1),args{15}(2),args{16}(1),args{16}(2));
            end
            props=trial;
            D=newD;
            drawFilteredMap();
            set(tab,'Data', [num2cell(D.Run),cellstr(D.Design_ID),cellstr(D.Point_type),...
                num2cell(round([D.E_star D.Inverse_h_star D.Power_W D.Speed_mm_s D.Hatch_um],3)),cellstr(D.Limit_check)]);
            if props.mode=="Fixed speed"
                fixedText=sprintf('fixed speed %.4g mm/s',props.v);
            else
                fixedText=sprintf('fixed power %.4g W',props.q);
            end
            set(propText,'String',sprintf('%s | %s | r_B %.4g um | l %.4g um\nInputs: %s. Literature defaults are illustrative, not approved machine settings.',...
                props.alloy,fixedText,props.r,props.l,props.source));
            outside=nnz(D.Limit_check=="Outside entered limits");
            unchecked=nnz(D.Limit_check~="Within entered limits" & D.Limit_check~="Outside entered limits");
            set(statusText,'ForegroundColor',[.18 .25 .34],'String',sprintf(...
                ['Applied: %s | alpha = %.4f | %s coding\n' ...
                'Factorial limits: E* %.5g - %.5g | H %.5g - %.5g\n' ...
                '%d runs: 4 factorial + 4 axial + %d centre | %d unique coordinates\n' ...
                '%d outside entered limits; %d not fully checked. Blue = proposed.'],...
                char(D.CCD_type(1)),D.Alpha(1),char(D.Factor_coding(1)),...
                bounds(1,1),bounds(1,2),bounds(2,1),bounds(2,2),...
                height(D),nc,size(unique([D.Coded_E D.Coded_H],'rows'),1),outside,unchecked));
            ok=true;
        catch ME
            if isempty(D)
                old='No valid design is plotted.';
            else
                old=sprintf('Diagram still shows %s (alpha = %.4f), %s.',char(D.CCD_type(1)),D.Alpha(1),char(D.Control_mode(1)));
            end
            reason=sprintf('%s\n\n%s',ME.message,old);
            set(statusText,'ForegroundColor',[.72 .13 .16],'String',...
                sprintf('NOT UPDATED. %s\nCheck the centre, offsets and input values. %s',old,ME.message));
        end
    end
    function drawFilteredMap(varargin)
        drawArgs=filteredArgs();
        if isempty(map)||~isgraphics(map), map=[]; end
        map=makeMap(drawArgs{:},map,logical(get(successful,'Value')),false);
        if get(overlay,'Value') && ~isempty(D), addCCD(map,D); end
        set(map,'CloseRequestFcn',@closeMap);
        uicontrol(map,'Style','checkbox','Units','normalized',...
            'Position',[.785 .949 .21 .032],'BackgroundColor','w',...
            'String','Show successful SX only','FontSize',11,...
            'Value',get(successful,'Value'),'Callback',@mapSuccessChanged);
        uicontrol(map,'Style','pushbutton','Units','normalized',...
            'Position',[.785 .906 .205 .038],'FontSize',11,'FontWeight','bold',...
            'String','Open DoE designer','Callback',@openDesigner);
        uicontrol(map,'Style','checkbox','Units','normalized',...
            'Position',[.785 .863 .21 .032],'BackgroundColor','w',...
            'String','Show proposed DoE','FontSize',11,...
            'Value',get(overlay,'Value'),'Callback',@mapOverlayChanged);
    end
    function drawArgs=filteredArgs()
        drawArgs=args;
        m=get(methodFilter,'Value');
        if m==2, drawArgs{3}=drawArgs{3}&args{9}; end
        if m==3
            eb=contains(upper(args{6}),'EB')|contains(upper(args{6}),'SEBM')|contains(upper(args{6}),'EBSM');
            drawArgs{3}=drawArgs{3}&eb;
        end
        f=get(alloyFilter,'Value');
        if f>1, drawArgs{3}=drawArgs{3}&args{5}==args{11}(f-1); end
        p=get(profileFilter,'Value');
        if p>1, drawArgs{3}=drawArgs{3}&args{20}==profileNames(p-1); end
        drawArgs{21}=logical(get(profileLabels,'Value'));
    end
    function mapSuccessChanged(src,~)
        set(successful,'Value',get(src,'Value'));
        drawFilteredMap();
    end
    function mapOverlayChanged(src,~)
        set(overlay,'Value',get(src,'Value'));
        drawFilteredMap();
    end
    function hideDesigner(src,~)
        set(src,'Visible','off');
        if isgraphics(map), figure(map); end
    end
    function openDesigner(varargin)
        set(ctrl,'Visible','on');
        figure(ctrl);
    end
    function closeMap(src,~)
        if isgraphics(ctrl), delete(ctrl); end
        delete(src);
    end
    function editInputs(varargin)
        p={'Alloy (your experimental material)','Beam profile / ring configuration','Scan strategy (held constant)',...
            'Layer thickness (um)','Effective beam radius (um)',...
            'Initial temperature T0 (K)','Absorptivity (0 < A <= 1)','Density (kg/m^3)',...
            'Specific heat Cp (J/kg/K)','Melting/liquidus temperature (K)',...
            'Source / note for this set of inputs','Minimum beam power (W; blank = unchecked)',...
            'Maximum beam power (W; blank = unchecked)','Minimum hatch spacing (um; blank = unchecked)',...
            'Maximum hatch spacing (um; blank = unchecked)','Minimum scan speed (mm/s; blank = unchecked)',...
            'Maximum scan speed (mm/s; blank = unchecked)'};
        q={props.alloy,props.profile,props.strategy,num2str(props.l,12),...
            num2str(props.r,12),num2str(props.T0,12),num2str(props.A,12),num2str(props.rho,12),...
            num2str(props.Cp,12),num2str(props.Tm,12),props.source,...
            optstr(props.qmin),optstr(props.qmax),optstr(props.hmin),optstr(props.hmax),optstr(props.vmin),optstr(props.vmax)};
        answ=inputdlg(p(1:11),'Fixed material and process inputs',1,q(1:11));
        if isempty(answ), return; end
        limans=inputdlg(p(12:end),'Optional machine limits (leave blank if unknown)',1,q(12:end));
        if isempty(limans), return; end
        answ=[answ;limans];
        trial=props;
        trial.alloy=answ{1}; trial.profile=answ{2}; trial.strategy=answ{3};
        fields={'l','r','T0','A','rho','Cp','Tm'};
        for i=1:numel(fields), trial.(fields{i})=str2double(answ{i+3}); end
        trial.source=answ{11};
        fields={'qmin','qmax','hmin','hmax','vmin','vmax'};
        for i=1:numel(fields)
            s=strtrim(answ{i+11}); trial.(fields{i})=str2double(s);
            if ~isempty(s)&&~isfinite(trial.(fields{i}))
                errordlg('Machine limits must be finite numbers or blank.','Invalid input'); return;
            end
        end
        try
            validateProps(trial);
        catch ME
            errordlg(ME.message,'Invalid input'); return;
        end
        previous=props; props=trial;
        [ok,reason]=refresh();
        if ~ok, props=previous; errordlg(reason,'CCD not updated','modal'); end
    end
    function exportTable(varargin)
        [ok,reason]=refresh();
        if ~ok, errordlg(reason,'CCD not updated','modal'); return; end
        if ~isfolder(outFolder), mkdir(outFolder); end
        [name,path]=uiputfile('*.xlsx','Save proposed CCD run table',fullfile(outFolder,'SX_CCD_runs.xlsx'));
        if isequal(name,0), return; end
        [~,base]=fileparts(name); file=fullfile(path,[base '.xlsx']);
        if strcmpi(file,sourceFile)
            errordlg('Select a different filename; the literature workbook must not be overwritten.','Protected input'); return;
        end
        if isfile(file)
            reply=questdlg('Replace the selected export workbook (all existing sheets)?','Confirm export','Replace','Cancel','Cancel');
            if ~strcmp(reply,'Replace'), return; end
        end
        tmp=[tempname(path) '.xlsx'];
        writetable(D,tmp,'Sheet','DoE runs');
        movefile(tmp,file,'f');
        writetable(D,fullfile(path,[base '.csv']));
        msgbox(sprintf('Saved %d proposed runs to Excel and CSV.\n%s',height(D),path),'Export complete');
    end
    function exportPlot(varargin)
        [ok,reason]=refresh();
        if ~ok, errordlg(reason,'CCD not updated','modal'); return; end
        if ~isfolder(outFolder), mkdir(outFolder); end
        [name,path]=uiputfile('*.png','Export current diagram',fullfile(outFolder,'SX_Nickel_Processing_Diagram_CCD.png'));
        if isequal(name,0), return; end
        [~,base]=fileparts(name);
        drawArgs=filteredArgs();
        exportFig=makeMap(drawArgs{:},[],logical(get(successful,'Value')),false);
        if get(overlay,'Value') && ~isempty(D), addCCD(exportFig,D); end
        cleanup=onCleanup(@()delete(exportFig));
        saveMap(exportFig,path,base);
        msgbox('Saved PNG (600 dpi), vector PDF and MATLAB FIG.','Export complete');
    end
end

function D=buildCCD(bounds,nc,a,logCoding,seed,p)
    validateProps(p);
    z=[-1 -1;1 -1;-1 1;1 1;-a 0;a 0;0 -a;0 a;zeros(nc,2)];
    n=size(z,1);
    typ=[repmat("Factorial",4,1);repmat("Axial",4,1);repmat("Centre",nc,1)];
    b=bounds;
    if logCoding, b=log10(b); end
    mid=mean(b,2)'; half=(b(:,2)-b(:,1))'/2;
    xy=mid+z.*half;
    if logCoding, xy=10.^xy; end
    if any(xy(:)<=0)||any(~isfinite(xy(:))), error('CCD generates non-positive or invalid coordinates.'); end
    E=xy(:,1); H=xy(:,2);
    K=2*(p.l*1e-6)*(p.r*1e-6)*p.rho*p.Cp*(p.Tm-p.T0)/p.A;
    if p.mode=="Fixed speed"
        v=repmat(p.v,n,1);
        q=E.*K.*(v*1e-3);
    else
        q=repmat(p.q,n,1);
        v=1e3*q./(K.*E);
    end
    h=p.r./H;
    if any(~isfinite([q;v;h])) || any([q;v;h]<=0)
        error('Calculated processing parameters must be positive and finite.');
    end
    Echeck=q./(K.*(v*1e-3));
    Hcheck=p.r./h;
    if any(abs(Echeck./E-1)>1e-10) || any(abs(Hcheck./H-1)>1e-10)
        error('Dimensional parameters do not reproduce the CCD coordinates.');
    end
    lm=[p.qmin p.qmax;p.hmin p.hmax;p.vmin p.vmax];
    check=repmat("Not checked",n,1);
    if all(isfinite(lm(:))), check(:)="Within entered limits";
    elseif any(isfinite(lm(:))), check(:)="Partial limits only"; end
    vals=[q h v]; bad=false(n,1);
    for k=1:3
        if isfinite(lm(k,1)), bad=bad|vals(:,k)<lm(k,1); end
        if isfinite(lm(k,2)), bad=bad|vals(:,k)>lm(k,2); end
    end
    check(bad)="Outside entered limits";
    id=compose("CCD-%02d",(1:n)');
    code=repmat("Linear",n,1); if logCoding, code(:)="Log10"; end
    type=repmat("Face-centred",n,1); if a>1, type(:)="Rotatable"; end
    D=table(id,typ,z(:,1),z(:,2),E,H,E.*H,q,v,h,check,...
        repmat(string(p.alloy),n,1),repmat(string(p.profile),n,1),repmat(string(p.strategy),n,1),...
        repmat(p.l,n,1),repmat(p.r,n,1),repmat(p.T0,n,1),repmat(p.A,n,1),...
        repmat(p.rho,n,1),repmat(p.Cp,n,1),repmat(p.Tm,n,1),repmat(string(p.source),n,1),...
        code,type,repmat(a,n,1),repmat(seed,n,1),repmat(p.mode,n,1),...
        repmat(p.qmin,n,1),repmat(p.qmax,n,1),repmat(p.hmin,n,1),repmat(p.hmax,n,1),...
        repmat(p.vmin,n,1),repmat(p.vmax,n,1),nan(n,1),nan(n,1),nan(n,1),nan(n,1),...
        'VariableNames',{'Design_ID','Point_type','Coded_E','Coded_H','E_star','Inverse_h_star','E0_star',...
        'Power_W','Speed_mm_s','Hatch_um','Limit_check','Alloy','Beam_profile','Scan_strategy',...
        'Layer_um','Radius_um','T0_K','Absorptivity','Density_kg_m3','Cp_J_kgK','Tm_K','Input_source',...
        'Factor_coding','CCD_type','Alpha','Random_seed','Control_mode','Power_min_W','Power_max_W','Hatch_min_um','Hatch_max_um',...
        'Speed_min_mm_s','Speed_max_mm_s','SX_area_pct','HAGB_pct','Crack_density_mm_per_mm2','Porosity_pct'});
    stream=RandStream('mt19937ar','Seed',seed);
    D=D(randperm(stream,n),:);
    D=addvars(D,(1:n)','Before',1,'NewVariableNames','Run');
end

function validateProps(p)
    if p.mode=="Fixed speed"
        fixed=p.v;
    elseif p.mode=="Fixed power"
        fixed=p.q;
    else
        error('Select fixed speed or fixed power.');
    end
    v=[fixed p.l p.r p.T0 p.A p.rho p.Cp p.Tm];
    if any(~isfinite(v))||any(v<=0)||p.A>1||p.Tm<=p.T0
        error('Fixed inputs must be positive and finite, A <= 1 and Tm > T0.');
    end
    lm=[p.qmin p.qmax;p.hmin p.hmax;p.vmin p.vmax];
    if any(lm(isfinite(lm))<0)||any(lm(:,1)>lm(:,2))
        error('Machine limits must be non-negative, and minimum cannot exceed maximum.');
    end
end
function s=optstr(v)
    s=''; if isfinite(v), s=num2str(v,12); end
end

function addCCD(fig,D)
    ax=get(fig,'CurrentAxes'); hold(ax,'on');
    blue=[.10 .36 .77];
    f=D(D.Point_type=="Factorial",:); f=sortrows(f,{'Coded_H','Coded_E'});
    ix=[1 2 4 3 1];
    plot(ax,f.E_star(ix),f.Inverse_h_star(ix),':','Color',blue,'LineWidth',1.4,'HitTest','off');
    t=D(D.Point_type=="Axial",:);
    if D.Alpha(1)>1
        [~,iL]=min(t.Coded_E); [~,iR]=max(t.Coded_E);
        [~,iB]=min(t.Coded_H); [~,iT]=max(t.Coded_H);
        ii=[iL iB iR iT iL];
        plot(ax,t.E_star(ii),t.Inverse_h_star(ii),'--','Color',blue,...
            'LineWidth',.8,'HitTest','off','HandleVisibility','off');
    end
    for k=1:2
        if k==1, s=t(t.Coded_H==0,:); s=sortrows(s,'Coded_E');
        else, s=t(t.Coded_E==0,:); s=sortrows(s,'Coded_H'); end
        plot(ax,s.E_star,s.Inverse_h_star,':','Color',blue,'LineWidth',1.1,'HitTest','off');
    end
    types=["Factorial" "Axial" "Centre"]; syms={'s','d','o'};
    for k=1:3
        ii=find(D.Point_type==types(k));
        if k==3, ii=ii(1); end
        for j=ii(:)'
            pt=plot(ax,D.E_star(j),D.Inverse_h_star(j),'LineStyle','none',...
                'Marker',syms{k},'MarkerSize',12+(k==3)*3,'MarkerFaceColor','none',...
                'MarkerEdgeColor',blue,'LineWidth',2);
            if k==3
                members=find(D.Point_type=="Centre");
            else, members=j; end
            pt.UserData=struct('DoERows',D(members,:));
            if k==3
                text(ax,D.E_star(j),D.Inverse_h_star(j)/1.15,sprintf('centre x%d',numel(members)),...
                    'Color',blue,'FontSize',9,'HorizontalAlignment','center','VerticalAlignment','top','Clipping','on');
            end
        end
    end
    annotation(fig,'textbox',[.10 .925 .65 .035],'String',...
        sprintf('CCD: %s | alpha = %.4f | %s coding | %d runs',...
            char(D.CCD_type(1)),D.Alpha(1),char(D.Factor_coding(1)),height(D)),...
        'EdgeColor','none','Color',blue,'FontSize',10,'HorizontalAlignment','center');
    annotation(fig,'textbox',[.10 .085 .65 .033],'String',...
        'Blue outline: square = factorial, diamond = axial, circle = centre (replicates).',...
        'EdgeColor','none','Color',blue,'FontSize',9.5,'HorizontalAlignment','center');
    set(fig,'CurrentAxes',ax);
end
