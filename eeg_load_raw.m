function EEG = eeg_load_raw(filename)

[~, ~, ext] = fileparts(filename);

switch lower(ext)
    case '.bdf'
        if exist('pop_biosig', 'file') ~= 2
            error('BDF-import unsuccessful: pop_biosig not found.');
        end
        EEG = pop_biosig(filename);

    case '.vhdr'
        if exist('pop_loadbv', 'file') ~= 2
            error('BrainVision-import unsuccessful: pop_loadbv not found.');
        end
        [folder, name, ext] = fileparts(filename);
        EEG = pop_loadbv(folder, [name ext]);

    otherwise
        error('raw data format not supported: %s', ext);
end

EEG = eeg_checkset(EEG);
end