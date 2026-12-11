% sweep.m — fixed chute (one exit speed) turning about corner D, vary only the launch angle:
% which angles land in each goal cup at corner A. Then opens the 3D board with an angle slider.
% Frame: origin A (low corner), x along A->D, y along A->B. Units: m, s. Runs in MATLAB or Octave, no toolboxes.

%% Board
L = 1.145;  W = 0.805;  g = 9.81;

%% Felt + slope, measured from the overhead full-board video (ball_video.mp4, 2026-10-30, scale from the board edges).
% Re-simulating that whole shot with these two numbers lands within 0.6 cm on average (1.8 cm max) of the real ball
% over 3.6 s. A speed-dependent drag fitted no better, so drag stays one constant.
% Re-fitted 2026-11-27 to 18 shots on the new ramp (WIN_20261127_15_14..15_38 videos), chosen so that it also matches
% what the team saw: 30 deg scores in the A-B cup, 60-64 deg overshoot the A-D cup (crossed 20-25 cm from A).
% Replays the filmed paths within 0.9 cm on average.
% Re-fitted 2026-12-11 to 9 shots (WIN_20261211_15_53..15_55, 30 and 57 deg settings, all missed): replays them
% within 1-2 cm on average. Measured exit speed 0.69-0.71 m/s at the old 59.2 mm release = 1.03 x ideal physics.
c_r = 0.357;                              % felt drag (m/s^2)
ag  = -0.423 * [cosd(61), sind(61)];      % slope pull (m/s^2) toward A, 61 deg from the A-D edge
% Chute: 発射台ver4 (A6発射台ver4.STL, 2026-12-11): floor 23.9 deg, 118.5 mm long, 40 mm side walls 43.2 mm apart.
% At release the ball sits against the backstop with its CENTRE 58.9 mm above the felt.
%  - rolling without slipping: v = sqrt(10/7 g drop); sharp chute -> felt corner costs v' = v (5 cos(theta) + 2) / 7
%  - measured from the 2026-12-11 videos: real exit speed = 1.03 x that (0.70 m/s)
% raise_mm: how much higher the backstop sits. 0 = ver4 as printed. 10 = A6発射台ver4_+10mm.STL
% (floor 24.7 mm longer up the slope, top step 22.6 mm further back, back wall 10 mm taller).
raise_mm = 0;
r_ball = 0.02135;  h_release = 0.0589 + raise_mm/1000;  th_ramp = 23.9 * pi/180;
drop = h_release - r_ball;                                % ball centre drop: 3.8 cm at raise_mm = 0
v0_ideal = sqrt(10/7 * g * drop) * (5*cos(th_ramp) + 2) / 7;   % ideal physics: 0.68 m/s at raise_mm = 0
v0 = 1.03 * v0_ideal;                     % measured: 0.70 m/s as printed, 0.78 m/s at +10 mm
chuteFile = 'chute_ver4.stl';  if raise_mm == 10, chuteFile = 'chute_ver4_plus10.stl'; elseif raise_mm == 6, chuteFile = 'chute_ver4_plus6.stl'; end

%% Goals (cups sit just off the felt edge, beside corner A)
cupA_B = [0.1364, 0.050]; % [centre along y, inner opening] on edge x=0 (A-B edge)   } from the goal STL (ゴール):
cupA_D = [0.1370, 0.050]; % [centre along x, inner opening] on edge y=0 (A-D edge)   } 5 mm walls, 50 mm inside

%% Launcher (CAD 発射台ver2 + 発射台固定台): the same 5 x 11.4 cm chute, now on a quarter-circle base in corner D.
% The chute turns about the corner, so the point where the ball meets the felt moves along an arc as the angle changes.
pivot  = [L, 0];          % corner D = centre of the quarter-circle base
r_exit = 0.225;           % chute floor meets the felt 225 mm from the corner (STL)
r_back = 0.112;           % chute back, from the corner (drawing only, STL)
r_base = [0.150, 0.200];  % base: raised inner disk / outer ring radius (drawing only, STL)
h_base = [0.030, 0.010];  % base heights: inner disk / ring (drawing only, STL). Peg on the ring at r = 180 mm locks the chute angle
P0at = @(th) pivot + r_exit * [-cosd(th(:)), sind(th(:))];   % exit point for each angle (deg), one row per angle
th_list = 0:0.1:90;       % angle (deg): 0 = chute along the D->A edge toward A, 90 = along the D-C edge
th_design = 30;           % angle the peg locks the chute at in the STL assembly; the 3D board opens here

S = struct('L', L, 'W', W, 'g', g, 'ag', ag, 'c_r', c_r, 'v0', v0, 'P0at', P0at, 'pivot', pivot, 'r_exit', r_exit, ...
           'r_back', r_back, 'r_base', r_base, 'h_base', h_base, 'cupA_B', cupA_B, 'cupA_D', cupA_D, 'th_design', th_design, 'chuteFile', chuteFile);
[win, hit, exitPt] = scoring_windows(S, th_list);

%% Self-check: ball released at rest with no drag must roll toward A
[~, e] = simulate([0.5 0.5], 0, 0, ag, 0, L, W);
assert(e(1) < 0.5 && e(2) < 0.5, 'gravity sign wrong / 重力の向きが逆');

%% Report: aim windows per cup / 各カップの成功角度範囲
names = {'A-B edge cup', 'A-D edge cup'};  namesJ = {'A-B辺のカップ', 'A-D辺のカップ'};
fprintf('\nExit speed %.2f m/s, felt drag %.2f, slope pull %.2f m/s^2, chute tip %.1f cm from corner D\n', v0, c_r, norm(ag), 100*r_exit);
fprintf('出口速度 %.2f m/s、フェルト抵抗 %.2f、傾斜の加速度 %.2f m/s^2、シュート先端はD角から %.1f cm\n\n', v0, c_r, norm(ag), 100*r_exit);
best = nan(2, 2);  fan = {zeros(0, 2), zeros(0, 2)};      % [v, angle]
for c = 1:2
    w = win{c};
    if isempty(w)
        fprintf('%s: NO angle scores from D at this exit speed / %s：この出口速度ではDからどの角度でも入らない\n', names{c}, namesJ{c});
        continue
    end
    for j = 1:size(w, 1)
        fprintf('%s: %.1f° to %.1f°  -> aim %.1f° (±%.1f°)\n', names{c}, w(j,1), w(j,2), mean(w(j,:)), diff(w(j,:))/2);
        fprintf('  %s：%.1f°～%.1f° → 狙い %.1f°（±%.1f°）\n', namesJ{c}, w(j,1), w(j,2), mean(w(j,:)), diff(w(j,:))/2);
        fan{c}(end+1,:) = [v0, mean(w(j,:))];
    end
    [~, k] = max(diff(w, 1, 2));                           % widest window = most forgiving aim
    best(c,:) = [v0, mean(w(k,:))];
end

%% How much the aim moves if the measured numbers are a bit off / 測定誤差で狙い角度がどれだけ動くか
fprintf('\nSensitivity (aim angle of each window) / 感度（各範囲の狙い角度）:\n');
cases = {'measured / 測定値', c_r, v0; 'drag -0.03', c_r-0.03, v0; 'drag +0.03', c_r+0.03, v0; ...
         'speed -0.05', c_r, v0-0.05; 'speed +0.05', c_r, v0+0.05};
for i = 1:size(cases, 1)
    S2 = S;  S2.c_r = cases{i,2};  S2.v0 = cases{i,3};
    w2 = scoring_windows(S2, th_list);
    txt = cell(1, 2);
    for c = 1:2
        if isempty(w2{c}), txt{c} = 'none / なし'; else, txt{c} = sprintf('%.1f° ', mean(w2{c}, 2)); end
    end
    fprintf('  %-18s  A-B cup: %-16s  A-D cup: %s\n', cases{i,1}, txt{1}, txt{2});
end
fprintf('\n');

%% Aim chart: where the ball leaves the board for every angle / 角度ごとの落下位置
along = nan(size(th_list(:)));
along(hit == 1) = exitPt(hit == 1, 2);  along(hit == 2) = exitPt(hit == 2, 1);
figure; hold on; grid on;
try, theme(gcf, 'light'); end   % readable text in MATLAB dark mode
hf = fill([0 90 90 0], 100*(cupA_B(1) + [-1 -1 1 1]*cupA_B(2)/2), [0.85 1 0.85], 'EdgeColor', 'none');
a1 = along;  a1(hit ~= 1) = NaN;  a2 = along;  a2(hit ~= 2) = NaN;   % NaN gaps keep both series (and the legend) even if one is empty
h1 = plot(th_list, 100*a1, 'r.');  h2 = plot(th_list, 100*a2, 'b.');
xlabel({'launch angle (deg): 0 = along D->A edge, 90 = into board', '発射角度（度）：0 = D→A辺に沿う、90 = 盤面の内側へ'});
ylabel({'where it leaves the board: distance from A (cm)', '盤面から落ちる位置：Aからの距離 (cm)'});
legend([hf h1 h2], sprintf('cup opening (%.1f-%.1f cm) / カップの開口部', 100*(cupA_B(1) + [-1 1]*cupA_B(2)/2)), 'leaves by A-B edge / A-B辺から落下', 'leaves by A-D edge / A-D辺から落下');
title({sprintf('Aim chart from D  (v0 = %.2f m/s, drag = %.2f)', v0, c_r), 'Dからの狙い角度チャート：緑の帯に入れば成功'});
xlim([0 90]); ylim([0 100]);

%% 3D board with the angle slider / 3D表示と角度スライダー
S.win = win;
board3d
