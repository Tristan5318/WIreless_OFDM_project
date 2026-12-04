function [d,folder] = latest(tag,required)

if nargin<2
    required = true;
end

root = fileparts(fileparts(mfilename('fullpath')));

pattern = ['task5_ultimate_' char(tag) '_*'];

files = dir(fullfile(root,'experiments','results', ...
    pattern,'stage_state.mat'));

if isempty(files)

    if required

        error('Run ultimate stage "%s" first.',char(tag));

    else

        d = [];
        folder = '';
        return;

    end

end

[~,k] = max([files.datenum]);

folder = files(k).folder;

d = load(fullfile(folder,files(k).name));

end