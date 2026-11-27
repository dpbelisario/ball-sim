function ramp_slider(f, S)
% ramp_slider(f, S) — adds controls to the 3D board figure f (made by board3d):
%   angle slider: ramp angle 0-90 deg (arrows = 0.1 deg, track click = 1 deg) -> path, ball, IN/MISS redraw live
%   height slider: release height of the ball centre above the felt (cm). Default (STL) is marked; changing it changes
%                  the exit speed (v ~ sqrt(drop)) and recomputes the scoring windows. A marker on the chute shows it.
%   buttons: Play (animate current shot), Stop, Aim A-B / Aim A-D (middle of that cup's widest window), 28-32 deg presets
% Moving a slider or pressing any button stops a running animation. Fresh board: close all; board3d
% ramp_slider — 3D表示に操作パネル：角度スライダー、ランプ高さスライダー（既定値に印）、再生／停止／狙いボタン、成功角度範囲。

ax = findobj(f, 'Type', 'axes');  ax = ax(1);
S.hmin = 0.03;  S.hmax = 0.10;            % height slider range (m)
S.h = S.h0;  S.v0 = S.v0h(S.h);
setappdata(f, 'S', S);                    % S changes with the height slider, so callbacks read it from here
zB = @(x, y) bilin(S.zc, min(max(x, 0), S.L)/S.L, min(max(y, 0), S.W)/S.W);
[h.sx, h.sy, h.sz] = sphere(16);
h.path  = plot3(ax, NaN, NaN, NaN, '-', 'LineWidth', 4, 'Color', [0.9 0 0]);   % red path, like the tracking video (grows during Play)
[Fc, Vc] = read_stl(fullfile(fileparts(mfilename('fullpath')), 'cad', 'chute.stl'));   % chute from the STL, set at S.th_design
h.chuteV = Vc;
h.chute = patch(ax, 'Faces', Fc, 'Vertices', Vc .* [1 -1 1], 'FaceColor', [0.1 0.1 0.12], 'EdgeColor', 'none', 'FaceLighting', 'gouraud');
% release-height marker: ball at the release point, a stem down to the felt and a label
h.relBall = surf(ax, NaN(2), NaN(2), NaN(2), 'FaceColor', [1 0.5 0], 'EdgeColor', 'none', 'FaceAlpha', 0.6);
h.relStem = plot3(ax, NaN, NaN, NaN, '-', 'Color', [0 0.6 0], 'LineWidth', 3);
h.relTxt  = text(ax, NaN, NaN, NaN, '', 'Color', [0 0.45 0], 'FontWeight', 'bold', 'BackgroundColor', [0.9 1 0.9], 'Clipping', 'off');
h.ball  = findobj(f, 'Tag', 'ball');
h.title = get(ax, 'Title');
h.fig   = f;
set(ax, 'Position', [0.08 0.40 0.88 0.50]);   % room for the extra slider row

% angle row
uicontrol(f, 'Style', 'text', 'Units', 'normalized', 'Position', [0.02 0.115 0.20 0.05], 'BackgroundColor', 'w', ...
          'String', 'Angle / 角度', 'FontWeight', 'bold');
h.ang = uicontrol(f, 'Style', 'slider', 'Units', 'normalized', 'Position', [0.22 0.12 0.62 0.045], ...
                  'Min', 0, 'Max', 90, 'Value', 45, 'SliderStep', [0.1 1]/90);
h.val = uicontrol(f, 'Style', 'text', 'Units', 'normalized', 'Position', [0.85 0.115 0.13 0.05], 'BackgroundColor', 'w', ...
                  'FontWeight', 'bold', 'FontSize', 12, 'String', '');
h.win = uicontrol(f, 'Style', 'text', 'Units', 'normalized', 'Position', [0.02 0.005 0.96 0.10], 'BackgroundColor', 'w', ...
                  'HorizontalAlignment', 'left', 'String', '');

% height row, default marked with a green tick above the slider
uicontrol(f, 'Style', 'text', 'Units', 'normalized', 'Position', [0.02 0.315 0.20 0.05], 'BackgroundColor', 'w', ...
          'String', 'Ramp height / 高さ', 'FontWeight', 'bold');
h.hgt = uicontrol(f, 'Style', 'slider', 'Units', 'normalized', 'Position', [0.22 0.32 0.62 0.045], ...
                  'Min', 100*S.hmin, 'Max', 100*S.hmax, 'Value', 100*S.h0, 'SliderStep', [0.1 1]/(100*(S.hmax - S.hmin)));
fx = 0.22 + 0.62*(S.h0 - S.hmin)/(S.hmax - S.hmin);
uicontrol(f, 'Style', 'text', 'Units', 'normalized', 'Position', [fx-0.07 0.362 0.14 0.03], 'BackgroundColor', 'w', ...
          'ForegroundColor', [0 0.5 0], 'FontWeight', 'bold', 'String', sprintf('▼ default %.1f cm', 100*S.h0));
h.hval = uicontrol(f, 'Style', 'text', 'Units', 'normalized', 'Position', [0.85 0.31 0.13 0.06], 'BackgroundColor', 'w', ...
                   'FontWeight', 'bold', 'String', '');
uicontrol(f, 'Style', 'pushbutton', 'Units', 'normalized', 'Position', [0.85 0.37 0.13 0.03], ...
          'String', 'Reset / 既定', 'Callback', @(~, ~) resetHeight(h, zB));

% preset angles: toggle buttons light up when the slider is on one; 'Snap' makes the slider jump between them only
h.presets = 28:32;  h.pre = zeros(1, numel(h.presets));
for i = 1:numel(h.presets)
    h.pre(i) = uicontrol(f, 'Style', 'togglebutton', 'Units', 'normalized', 'Position', [0.02 + 0.09*(i-1) 0.255 0.08 0.05], ...
                         'String', sprintf('%d°', h.presets(i)));
end
h.snap = uicontrol(f, 'Style', 'checkbox', 'Units', 'normalized', 'Position', [0.48 0.255 0.40 0.05], 'BackgroundColor', 'w', ...
                   'String', 'Snap to 28–32° / 28～32°にスナップ');

btn = @(x, w, str, fn) uicontrol(f, 'Style', 'pushbutton', 'Units', 'normalized', 'Position', [x 0.185 w 0.055], ...
                                  'String', str, 'Callback', fn);
btn(0.02, 0.15, 'Play / 再生',          @(~, ~) play(h, zB));
btn(0.18, 0.15, 'Stop / 停止',          @(~, ~) bump(f));
btn(0.34, 0.19, 'Aim A-B / 狙い A-B',   @(~, ~) goaim(h, zB, 1));
btn(0.54, 0.19, 'Aim A-D / 狙い A-D',   @(~, ~) goaim(h, zB, 2));
btn(0.75, 0.11, '⟲ 15°',               @(~, ~) spin(ax, -15));     % turn the table counterclockwise (seen from above)
btn(0.87, 0.11, '⟳ 15°',               @(~, ~) spin(ax, +15));     % clockwise

% rotation: flat on the table only. Freeze axes size/limits so nothing rescales or jumps while turning,
% and if the mouse rotate tool is used, snap the tilt back so it only turns around the vertical axis.
axis(ax, 'vis3d');
set(ax, 'XLimMode', 'manual', 'YLimMode', 'manual', 'ZLimMode', 'manual');
[~, h.el] = view(ax);
try
    r3 = rotate3d(f);
    set(r3, 'ActionPostCallback', @(~, ev) view(ev.Axes, getaz(ev.Axes), h.el));
end

cb = @(~, ~) redraw(h, zB);
set([h.ang h.snap], 'Callback', cb);
set(h.hgt, 'Callback', @(~, ~) setHeight(h, zB));        % on release: recomputing the windows takes a moment
for i = 1:numel(h.presets)
    set(h.pre(i), 'Callback', @(~, ~) gopreset(h, zB, i));
end
try   % live update while dragging (MATLAB); Octave just updates on release
    addlistener(h.ang, 'ContinuousValueChange', cb);
end
set(h.ang, 'Value', S.th_design);   % open at the design's angle (STL peg position)
setHeight(h, zB);
end

function setHeight(h, zB)   % height slider moved: new exit speed, new scoring windows, redraw
S = getappdata(h.fig, 'S');
S.h = round(get(h.hgt, 'Value') * 10) / 1000;     % 1 mm steps, metres
S.v0 = S.v0h(S.h);
w = scoring_windows(S, 0:0.1:90);  S.win = w;
for c = 1:2                                       % aim = middle of the widest window
    if isempty(w{c}), S.best(c, :) = [S.v0 NaN]; else, [~, k] = max(diff(w{c}, 1, 2)); S.best(c, :) = [S.v0 mean(w{c}(k, :))]; end
end
setappdata(h.fig, 'S', S);
if abs(S.h - S.h0) < 5e-4, tag = ' (default)'; else, tag = sprintf(' (%+.1f)', 100*(S.h - S.h0)); end
set(h.hval, 'String', {sprintf('%.1f cm%s', 100*S.h, tag), sprintf('%.2f m/s', S.v0)});
set(h.win, 'String', windowText(S));
redraw(h, zB);
end

function resetHeight(h, zB)
S = getappdata(h.fig, 'S');
set(h.hgt, 'Value', 100*S.h0);
setHeight(h, zB);
end

function spin(ax, d)   % turn the view around the vertical axis only, keep the tilt
[az, el] = view(ax);
view(ax, az + d, el);
end

function az = getaz(ax)
[az, ~] = view(ax);
end

function s = windowText(S)   % "A-B cup: 21.1-24.9°, ...  |  A-D cup: ..." in both languages
part = cell(1, 2);
for c = 1:2
    w = S.win{c};
    if isempty(w), part{c} = 'none from here / ここからは入らない'; continue; end
    part{c} = strjoin(arrayfun(@(j) sprintf('%.1f–%.1f°', w(j,1), w(j,2)), 1:size(w, 1), 'UniformOutput', false), ',  ');
end
s = {sprintf('Scores / 成功範囲   A-B cup / A-Bカップ: %s', part{1}), ...
     sprintf('                    A-D cup / A-Dカップ: %s', part{2}), ...
     sprintf('Release height / 高さ %.1f cm  ->  exit speed / 出口速度 %.2f m/s', 100*S.h, S.v0)};
end

function id = bump(f)   % new run id: any animation still looping sees the change and stops
id = getappdata(f, 'run');  if isempty(id), id = 0; end
id = id + 1;  setappdata(f, 'run', id);
end

function gopreset(h, zB, i)   % preset button: jump to that angle and play the shot
set(h.ang, 'Value', h.presets(i));
play(h, zB);
end

function goaim(h, zB, c)
S = getappdata(h.fig, 'S');
if isnan(S.best(c, 2)), return; end   % no scoring angle for that cup from here
set(h.ang, 'Value', S.best(c, 2));
play(h, zB);
end

function play(h, zB)
S = getappdata(h.fig, 'S');
[p, z] = redraw(h, zB);
if isempty(h.ball), return; end
n = size(p, 1);
k = [1:5:n, n];                                   % every 5th point = 50 ms frames, real time
fall = linspace(z(end), S.r, 6)';                 % ball drops to the table if it left the board
id = bump(h.fig);
for i = [k, -(1:numel(fall))]
    if ~ishandle(h.fig) || getappdata(h.fig, 'run') ~= id, return; end   % stopped, slider moved, or closed
    if i > 0
        x = p(i,1); y = p(i,2); zz = z(i);
        set(h.path, 'XData', p(1:i,1), 'YData', -p(1:i,2), 'ZData', z(1:i));   % red line follows the ball
    else
        x = p(n,1); y = p(n,2); zz = fall(-i);
    end
    set(h.ball, 'XData', x + S.r*h.sx, 'YData', -y + S.r*h.sy, 'ZData', zz + S.r*h.sz/S.zExag);
    drawnow; pause(0.05);
end
end

function z = bilin(zc, u, w)   % felt height from corner heights A B C D, u along A->D, w along A->B
z = zc(1)*(1-u).*(1-w) + zc(2)*(1-u).*w + zc(3)*u.*w + zc(4)*u.*(1-w);
end

function [p, z] = redraw(h, zB)
S = getappdata(h.fig, 'S');
bump(h.fig);                                      % stop any running animation
th = round(get(h.ang, 'Value') * 10) / 10;        % 0.1 deg steps
if get(h.snap, 'Value')                           % snap: only the preset angles
    [~, i] = min(abs(h.presets - th));  th = h.presets(i);  set(h.ang, 'Value', th);
end
for i = 1:numel(h.presets), set(h.pre(i), 'Value', abs(th - h.presets(i)) < 0.05); end   % light up the matching preset
set(h.val, 'String', sprintf('%.1f°', th));
[hit, e, p] = simulate(S.P0at(th), S.v0, th, S.ag, S.c_r, S.L, S.W);
z = zB(p(:,1), p(:,2)) + S.r;                     % drawn mirrored (-y), same as board3d
set(h.path, 'XData', p(:,1), 'YData', -p(:,2), 'ZData', z);
dth = th - S.th_design;  Rm = [cosd(-dth), -sind(-dth); sind(-dth), cosd(-dth)];   % turn the STL chute about corner D
xy = (h.chuteV(:, 1:2) - S.pivot) * Rm.' + S.pivot;
set(h.chute, 'Vertices', [xy(:,1), -xy(:,2), h.chuteV(:,3)]);
% release marker: ball centre S.h above the felt, back up the chute from the tip by (drop / tan(chute slope))
rr = S.r_exit - (S.h - S.r_ball) / tand(S.th_ramp);
q = S.pivot + rr * [-cosd(th), sind(th)];  zf = zB(q(1), q(2));
set(h.relBall, 'XData', q(1) + S.r*h.sx, 'YData', -q(2) + S.r*h.sy, 'ZData', zf + S.h + S.r*h.sz/S.zExag);
set(h.relStem, 'XData', [q(1) q(1)], 'YData', -[q(2) q(2)], 'ZData', [zf, zf + S.h]);
set(h.relTxt, 'Position', [q(1), -q(2) - 0.03, zf + S.h + 0.03], 'String', sprintf('h = %.1f cm', 100*S.h));
if ~isempty(h.ball)
    set(h.ball, 'XData', e(1) + S.r*h.sx, 'YData', -e(2) + S.r*h.sy, 'ZData', z(end) + S.r*h.sz/S.zExag);
end
if hit == 1 && abs(e(2) - S.cupA_B(1)) <= S.cupA_B(2)/2
    res = 'IN: cup on A-B edge / 成功：A-B辺のカップ';  col = [0.75 0 0];
elseif hit == 2 && abs(e(1) - S.cupA_D(1)) <= S.cupA_D(2)/2
    res = 'IN: cup on A-D edge / 成功：A-D辺のカップ';  col = [0 0 0.75];
elseif hit == 0
    res = 'MISS: stopped, or left by the far side / 失敗：停止、または反対側から落下';  col = [0.4 0.4 0.4];
else
    edgeName = {'A-B', 'A-D'};
    along = e(3 - hit);                           % position along the edge it crossed, measured from A
    cup = {S.cupA_B, S.cupA_D};  cr = 100*(cup{hit}(1) + [-1 1]*cup{hit}(2)/2);
    res = sprintf('MISS: off the %s edge %.0f cm from A (cup = %.1f-%.1f cm) / 失敗：%s辺、Aから %.0f cm で落下', ...
                  edgeName{hit}, 100*along, cr(1), cr(2), edgeName{hit}, 100*along);  col = [0.4 0.4 0.4];
end
set(h.title, 'String', {sprintf('Angle / 角度 %.1f°   height / 高さ %.1f cm   (exit speed / 出口速度 %.2f m/s)', th, 100*S.h, S.v0), res}, 'Color', col);
end
