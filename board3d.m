% board3d.m — 3D view of the tilted board, cups and both best shots. Called at the end of sweep.m
% (uses its workspace: L, W, S, P0at, best, fan, cupA_B, cupA_D, ag, c_r, g). Plain MATLAB graphics, no toolboxes.
% View matches the table photo: A (goal) back-left, D (blue launcher) back-right, B front-left, C front-right.
% The sim frame (y = A->B) is mirrored vs. that view, so everything is drawn at -y.

zExag = 2;            % ponytail: tilt is only a few cm, so z is drawn 2x. Set 1 for true scale
r = 0.02135;          % golf ball radius
zc = [3.0 6.5 6.5 3.0]/100; % felt height at corners A B C D (m above table), from the team's board STL (板ver3). Drawing only:
                      % the physics uses the slope measured from the video
zBoard = @(x, y) zc(1)*(1-x/L).*(1-y/W) + zc(2)*(1-x/L).*(y/W) + zc(3)*(x/L).*(y/W) + zc(4)*(x/L).*(1-y/W);

figure('Color', 'w'); hold on; grid on;
set(gca, 'Position', [0.08 0.33 0.88 0.53]);   % room at the bottom for the controls
try, theme(gcf, 'light'); end   % MATLAB dark mode greys out all text; force light (no-op on older MATLAB/Octave)
daspect([1 1 1/zExag]); view(-10, 50);
xlabel({'x (m), A -> D', 'x (m)、A→D'}); ylabel({'distance from A-D edge (m)', 'A-D辺からの距離 (m)'}); zlabel({'z (m)', '高さ (m)'});

% table, felt, board edges
surf([-0.2 L+0.1; -0.2 L+0.1], -[-0.2 -0.2; W+0.1 W+0.1], zeros(2), 'FaceColor', [0.93 0.85 0.7], 'EdgeColor', 'none');
% CAD parts from the team's STL export, converted to board coordinates (cad/*.stl): board, goal, launcher base (2 pegs)
here = fileparts(mfilename('fullpath'));
cad = {'board', [0.62 0.62 0.62]; 'goal', [0.15 0.15 0.15]; 'base', [0.3 0.3 0.35]};
for k = 1:size(cad, 1)
    [Fc, Vc] = read_stl(fullfile(here, 'cad', [cad{k,1} '.stl']));
    patch('Faces', Fc, 'Vertices', Vc .* [1 -1 1], 'FaceColor', cad{k,2}, 'EdgeColor', 'none', 'FaceLighting', 'gouraud');
end
[bx, by] = meshgrid([0 L], [0 W]);
surf(bx, -by, zBoard(bx, by) + 0.0005, 'FaceColor', [0.75 0.75 0.75], 'EdgeColor', 'k');   % felt top, outlined
try, camlight('headlight'); end
lbl = {'A', 'B', 'C', 'D'};  cx4 = [0 0 L L];  cy4 = [0 W W 0];
off = 0.07;                                      % labels sit just outside each corner, boxed so they read on any background
for k = 1:4
    text(cx4(k) + off*sign(cx4(k) - L/2), -(cy4(k) + off*sign(cy4(k) - W/2)), zc(k) + 0.05, lbl{k}, ...
         'FontWeight', 'bold', 'FontSize', 18, 'Color', 'k', 'BackgroundColor', [1 1 0.75], 'EdgeColor', 'k', 'Clipping', 'off', ...
         'HorizontalAlignment', 'center');
end

% paths: roll on felt, then fall off the edge into the cup
[sxp, syp, szp] = sphere(16);
ball = surf(r*sxp, r*syp, r*szp, 'FaceColor', [1 0.5 0], 'EdgeColor', 'none', 'Tag', 'ball');
cols = 'rb';  names = {'cup on A-B edge', 'cup on A-D edge'};  namesJ = {'A-B辺のカップ', 'A-D辺のカップ'};
P = cell(1, 2);
fanCol = {[1 0.7 0.7], [0.7 0.7 1]};          % faint: every scoring angle from the sweep table
for c = 1:2
    for j = 1:size(fan{c}, 1)
        [~, ~, p] = simulate(P0at(fan{c}(j,2)), fan{c}(j,1), fan{c}(j,2), ag, c_r, L, W);
        plot3(p(:,1), -p(:,2), zBoard(min(max(p(:,1), 0), L), min(max(p(:,2), 0), W)) + r, '-', 'Color', fanCol{c});
    end
end
for c = 1:2
    if isnan(best(c,2)), continue; end                 % no scoring angle for this cup
    [~, ~, p] = simulate(P0at(best(c,2)), best(c,1), best(c,2), ag, c_r, L, W);
    z = zBoard(min(max(p(:,1), 0), L), min(max(p(:,2), 0), W)) + r;
    vel = (p(end,:) - p(end-1,:)) / 0.01;               % path is sampled every 10 ms
    tf = (0:0.01:sqrt(2*z(end)/g))';                    % free fall from edge height to table
    drop = [p(end,:) + tf*vel, z(end) - 0.5*g*tf.^2];
    drop(:,3) = max(drop(:,3), r);
    lim = -(0.05 - r);                                  % cup back wall (50 mm inside) stops the ball
    if c == 1, drop(:,1) = max(drop(:,1), lim); else, drop(:,2) = max(drop(:,2), lim); end
    P{c} = [p z; drop];
    plot3(P{c}(:,1), -P{c}(:,2), P{c}(:,3), [cols(c) '--'], 'LineWidth', 1.5);
end

yt = get(gca, 'YTick');  set(gca, 'YTickLabel', arrayfun(@(v) sprintf('%.1f', -v), yt, 'UniformOutput', false));  % show distances as positive

% controls: angle slider (0-90 deg) + Play / Stop / Aim buttons, all on this figure
S.zc = zc;  S.r = r;  S.zExag = zExag;  S.best = best;
ramp_slider(gcf, S);
