function local = eeg_pipeline_local_paths_from_txt(path_filename)
% eeg_pipeline_local_paths
% Reads local paths from the nearest PATHS.txt in this folder or a parent folder.

if nargin < 1
    path_filename = 'PATHS.txt';
end

[~, ~, extension] = fileparts(path_filename);

if ~isempty(extension)
    if ~strcmpi(extension, '.txt')
        error('eeg_pipeline_local_paths_from_txt:InvalidFileName', ...
            'The provided path filename must be a .txt file.');
    end
else
    path_filename = [char(path_filename) '.txt'];
end

local = struct();
local.toolboxes = struct();

path_info = readlines(find_paths_file(path_filename));

profile_idx = find(strcmp(path_info, "***"));

for P = 1:numel(profile_idx)
    if P < numel(profile_idx)
        profile_end = profile_idx(P+1) - 1;
    else
        profile_end = numel(path_info);
    end
    
    profile_lines = path_info(profile_idx(P)+1:profile_end);

    profile_name = lower(strtrim(extractAfter(profile_lines(1), ':')));

    local.(profile_name) = struct();
    local.(profile_name).source_eeg_root  = get_path_from_lines(profile_lines, 'source_eeg_root');
    local.(profile_name).source_beh_root  = get_path_from_lines(profile_lines, 'source_beh_root');
    local.(profile_name).bids_root        = get_path_from_lines(profile_lines, 'bids_root');
    local.(profile_name).derivatives_root = get_path_from_lines(profile_lines, 'derivatives_root');

    % unless we change config to create toolbox path names based on profile names, we should add the default profiles as fields, so config doesn't crash
    toolbox_profile_name = profile_name;
    if strcmp(toolbox_profile_name, "hpc_hummel")
        toolbox_profile_name = "hpc";
    end
    local.toolboxes = add_toolbox_paths(local.toolboxes, toolbox_profile_name, profile_lines);

end

function paths_file = find_paths_file(path_filename)
    current_dir = fileparts(mfilename('fullpath'));
    while true
        candidate = fullfile(current_dir, path_filename);
        if isfile(candidate)
            paths_file = candidate;
            return;
        end

        parent_dir = fileparts(current_dir);
        if strcmp(parent_dir, current_dir)
            error('eeg_pipeline_local_paths_compilate: PathsFileNotFound', ...
                'Could not find %s in the function folder or any parent folder.', path_filename);
        end
        current_dir = parent_dir;
    end
end

function path = get_path_from_lines(profile_lines, field_name)
    line_idx = find(startsWith(strtrim(profile_lines), string(field_name) + ":"), 1);
    if ~isempty(line_idx)
        path = strtrim(extractAfter(profile_lines(line_idx), ':'));
    else
        path = "";
    end
end

function toolboxes = add_toolbox_paths(toolboxes, profile_name, profile_lines)
    tbs = ["eeglab", "erplab", "faster"];
    p_tb_names = strings(size(tbs));

    for i = 1:numel(tbs)
        p_tb_names(i) = sprintf('%s_%s', tbs(i),profile_name);
    end

    for tb = 1:3
        tb_fieldname = p_tb_names(tb);
        toolboxes.(tb_fieldname) = get_path_from_lines(profile_lines, tbs(tb));
    end
end
  
end