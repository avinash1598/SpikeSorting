clear all

mex -setup C++
mexcuda -setup

filename = dir("*.cu");

for i = 8:numel(filename)
    mexcuda(filename(i).name)
end
