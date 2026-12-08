function calCrystalDlg(src, event)

%% initial checks

% check for ga function

if ~license('test', 'GADS_Toolbox')
    errordlg('MATLAB Global Optimization Toolbox required for calibration')
    return
end

% check for image

mainFigure = ancestor(src, 'figure', 'toplevel');
obj = get(mainFigure, 'UserData');
if isnumeric(obj.detector.image)
    errordlg('Load and process detector image prior to calibration')
    return
end

% close dlgs

delete(getappdata(mainFigure, 'calDetectorDlg'));
delete(getappdata(mainFigure, 'processDlg'));

%% build cb

[cb, ~, ex] = createCB(src, mfilename);
if ex
    return
end
name = 'Crystal Calibration';

% poi selection

h = addMessage(cb);
h.Text = 'POI Selection';
h.FontWeight = 'Bold';
h.FontSize = 20;

newRow(cb);
h = addMessage(cb, 9);
h.Text = 'ROI Search Num:';
setGap(cb, [0 10])
h = addEdit(cb, [0 4]);
h(2).Tag = 'ROI num:';
setGap(cb, [10 10]);

newRow(cb);
h = addMessage(cb, 7);
h.Text = 'POI Selection:';
setGap(cb, [0 10]);
h = addRadio(cb, [3 3 3], 3, 'h', 'off');
h(1).Text = 'Mean';
h(2).Text = 'Max';
h(3).Text = 'Exact';
set(h, 'Tag', 'poiRadio');

newRow(cb);
h = addMessage(cb, 8);
h.Text = 'ROI Selection:';
setGap(cb, [0 10]);
h = addButton(cb,5);
h.Text = 'Auto';
h.Tag = h.Text;
h = addButton(cb,5);
h.Text = 'Manual';
h.Tag = h.Text;

% calibration

setGap(cb, [10 20]);
newRow(cb);
h = addMessage(cb);
h.Text = 'Calibration';
h.FontWeight = 'Bold';
h.FontSize = 20;
setGap(cb, [10 10]);

newRow(cb);
h = addMessage(cb, 5);
h.Text = 'Pop Size:';
setGap(cb, [0 10])
h = addEdit(cb, [0 4]);
h(2).Tag = 'Pop Size:';
setGap(cb, [10 10]);

setGap(cb, [10 0]);
newRow(cb);
h = [addEdit(cb, 3) addEdit(cb, 3) addEdit(cb, 3) addEdit(cb, 3)];
h(1).Text = '± x';
h(3).Text = '± y';
h(5).Text = '± z';
h(7).Text = '± V';
set(h, 'Tag', 'calEdit');
setGap(cb, [10 10]);

newRow(cb);
h = addRadio(cb, 2, 2, 'h', 'off');
h(1).Text = 'xyz';
h(2).Text = 'abc';
set(h, 'Tag', 'calRadio');

newRow(cb);
h = addButton(cb, 5);
h.Text = 'Solve';
h.Tag = h.Text;

%% build combined

[new, fig, ax] = createCombined(mainFigure, cb, name);

% recover original DENNIS handle names
% Dolan tags and then names after combining in his examples

% h_roiRadio = [findobj(new, 'text', 'Auto'), findobj(new, 'text', 'Manual')]; % necessary to specify order here
h_roiButtonAuto = findobj(new,'text','Auto');
h_roiButtonManual = findobj(new,'text','Manual');
h_roiEdit = findobj(new, 'tag', 'ROI num:');
h_poiRadio = findobj(new, 'tag', 'poiRadio');

h_calSizeEdit = findobj(new, 'tag', 'Pop Size:');
h_calBoundsEdit = findobj(new, 'tag', 'calEdit');
h_calRadio = findobj(new, 'tag', 'calRadio');
h_calButton = findobj(new, 'tag', 'Solve');

%% set defaults

obj = get(mainFigure, 'UserData');
obj = changeObject(obj, 'calibration', 'type', 'crystal');
obj = changeObject(obj, 'crystal', 'orientationSystem', 'xyz'); % abc may not search entire space

set(ax, 'FontSize', 16)
set(ax.Title, 'Visible', 'off');
hold(ax, 'on')
view(obj.detector.image, 'show', ax);
axis(ax, 'equal');
delete(findobj(fig, 'type', 'colorbar'));
if str2double(mainFigure.UserData.externalUserData.version(1:end-1)) > 2025
    ax.Toolbar.Expanded = 'on'; % introduced in 2026a
end

set(h_roiEdit(1), 'Value', num2str(obj.calibration.opts.roiNum, '%d'));

set(h_calSizeEdit(1), 'Value', num2str(obj.calibration.opts.gaOpts.PopulationSize, '%.0g'));
set(h_calBoundsEdit(2), 'Value', num2str(obj.calibration.searchBounds(1)));
set(h_calBoundsEdit(4), 'Value', num2str(obj.calibration.searchBounds(2)));
set(h_calBoundsEdit(6), 'Value', num2str(obj.calibration.searchBounds(3)));
set(h_calBoundsEdit(8), 'Value', num2str(obj.calibration.searchBounds(4)));

if strcmp(obj.crystal.orientationSystem, 'abc') % just here in case I ever decide not to force xyz above
    set(h_calRadio(2), 'Value', 1);
end
ax.Toolbar.Visible = 'on';
ax.Toolbar.SelectionChangedFcn = @reShowToolbar;

%% set callbacks

% set(get(h_roiRadio(1),'parent'), 'SelectionChangedFcn', {@changeROIRadio, mainFigure, h_roiRadio, ...
%     h_roiEdit, ax})
set(h_roiButtonAuto, 'ButtonPushedFcn', {@changeROIRadio, mainFigure, ...
    h_roiEdit, ax});
set(h_roiButtonManual, 'ButtonPushedFcn', {@changeROIRadio, mainFigure, ...
    h_roiEdit, ax});
set(h_roiEdit, 'ValueChangedFcn', {@changeROIEdit, mainFigure, h_roiEdit, ...
    ax});
set(get(h_poiRadio(1),'parent'), 'SelectionChangedFcn', {@changePOIRadio, mainFigure, h_poiRadio, ...
    ax})

set(h_calSizeEdit, 'ValueChangedFcn', {@changeCalSizeEdit, mainFigure, ...
    h_calSizeEdit});
set(findobj(h_calBoundsEdit, 'type', 'uieditfield'), 'ValueChangedFcn', {@changeEdit, mainFigure, h_calBoundsEdit, ...
    nan, 'calibration', 'searchBounds'});
set(get(h_calRadio(1), 'parent'), 'SelectionChangedFcn', {@changeCalRadio, mainFigure, h_calRadio, ...
    h_calBoundsEdit})
set(h_calButton, 'ButtonPushedFcn', {@pressCalButton, mainFigure, get(h_calRadio(1), 'parent')})

%% initial solve

% obj = calROI(obj);
% obj = calCC(obj);
% obj = calPOI(obj);
% plot(ax, obj.calibration.poi(:,1), obj.calibration.poi(:,2), ...
%     '*', 'color', 'r', 'markersize', 5);
set(mainFigure, 'UserData', obj);

end

%% callback functions

function changeROIRadio(src, event, mainFigure, hEdit, ax)
obj = get(mainFigure, 'UserData');
str = get(src, 'Text');
obj = changeObject(obj, 'calibration', 'opts', 'roiSelect', str);
delete(findobj(ax,'Type','Line'))
obj = calROI(obj, ax);
if isempty(obj.calibration.roi) % user didn't pick anything
    set(hEdit(2), 'Enable', 'on');
    set(hEdit(2), 'Value', '3');
    obj = changeObject(obj, 'calibration', 'opts', 'roiNum', 3);
    obj = changeObject(obj, 'calibration', 'opts', 'roiSelect', 'auto');
    obj = calROI(obj);
end
obj = calCC(obj);
obj = calPOI(obj);
plot(ax, obj.calibration.poi(:,1), obj.calibration.poi(:,2), 'r*', ...
    'markersize', 5);
set(hEdit(1), 'Value', num2str(obj.calibration.opts.roiNum, '%d'));
set(mainFigure, 'UserData', obj);
end

function changeROIEdit(src, event, mainFigure, h, ax)
obj = get(mainFigure, 'UserData');
obj = changeObject(obj, 'calibration', 'opts', 'roiNum', editExtract(h));
set(h(1), 'Value', num2str(obj.calibration.opts.roiNum, '%d'));
obj = calROI(obj, ax);
obj = calCC(obj);
obj = calPOI(obj);
delete(findobj(ax,'Type','Line'))
plot(ax, obj.calibration.poi(:,1), obj.calibration.poi(:,2), 'r*', ...
    'markersize', 5);
set(mainFigure, 'UserData', obj);
end

function changePOIRadio(src, event, mainFigure, hRadio, ax)
obj = get(mainFigure, 'UserData');
str = get(get(src, 'SelectedObject'), 'Text');
obj = changeObject(obj, 'calibration', 'opts', 'poiType', str);
try
    obj = calPOI(obj);
    delete(findobj(ax,'Type','Line'))
    plot(ax, obj.calibration.poi(:,1), obj.calibration.poi(:,2), 'r*', ...
        'markersize', 5);
catch
end
set(mainFigure, 'UserData', obj);
end

function changeCalSizeEdit(src, event, mainFigure, h)
obj = get(mainFigure, 'UserData');
obj = changeObject(obj, 'calibration', 'opts', 'gaPopulation', editExtract(h));
set(h(1), 'Value', num2str(obj.calibration.opts.gaOpts.PopulationSize, '%.0g'));
set(mainFigure, 'UserData', obj);
end

function changeCalRadio(src, event, mainFigure, hRadio, hEdit)
obj = get(mainFigure, 'UserData');
str = get(get(src, 'SelectedObject'), 'Text');
set(hEdit(1), 'Text', ['± R', str(1)]);
set(hEdit(3), 'Text', ['± R', str(2)]);
set(hEdit(5), 'Text', ['± R', str(3)]);
obj = changeObject(obj, 'crystal', 'orientationSystem', str);
set(mainFigure, 'UserData', obj);

% maintain consistent orientation system

db = findCrystalDlg(mainFigure);
if isempty(db)
    return
end
h = findobj(db,'Tag','rsys');
h = get(h(1),'Parent');
if ~strcmpi(h.SelectedObject.Text, obj.crystal.orientationSystem)
    h.SelectedObject.Value = 0;
    h.SelectionChangedFcn{1}(h,[],h.SelectionChangedFcn{2:end});
end
end

function pressCalButton(src, event, mainFigure, hRadio)

uistack(ancestor(src,'figure'), 'bottom');
obj = get(mainFigure, 'UserData');
[obj, score] = calSolve(obj);
set(mainFigure, 'UserData', obj);
fprintf('Final GA score of %d\n', score);
updatePlotPredictionAnalysis(mainFigure);

% update crystal dialog sliders (references updated in calSolve)

db = findCrystalDlg(mainFigure);
if isempty(db)
    return
end
set(findobj(db, 'Tag', 'rs'), 'Value', 0); % rotation
set(findobj(db, 'Tag', 'rt'), 'Value', '0');
set(findobj(db, 'Tag', 'ss'), 'Value', obj.crystal.volumeRatio); % size
set(findobj(db, 'Tag', 'st'), 'Value', num2str(obj.crystal.volumeRatio));

end

function db = findCrystalDlg(mainFigure)
db = [];
badFlag = true;
if isappdata(mainFigure, 'crystalDlg')
    db = getappdata(mainFigure, 'crystalDlg');
    if isvalid(db)
        if ishandle(db.Figure)
            db = db.Figure;
            badFlag = false;
        end
    end
end
if badFlag
    db = [];
end
end



