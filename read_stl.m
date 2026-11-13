function [F, V] = read_stl(fn)
% read_stl(fn) — faces/vertices of a binary STL (the cad/*.stl files, already in board coordinates, metres).
% Plain fread so it runs the same on any MATLAB (and Octave).
fid = fopen(fn, 'r');
fread(fid, 80, 'uint8');                          % header
n = fread(fid, 1, 'uint32');
d = fread(fid, [12, n], '12*float32', 2);         % per triangle: normal + 3 vertices, then 2 spare bytes
fclose(fid);
V = reshape(d(4:12, :), 3, []).';
F = reshape(1:3*n, 3, []).';
end
