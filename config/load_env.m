function env = load_env()
%LOAD_ENV Read key=value pairs from config/.env file.
%   env = load_env() returns a struct with fields for each key.

    env_path = fullfile(fileparts(mfilename('fullpath')), '.env');

    if ~isfile(env_path)
        error('load_env:notFound', ...
            'File not found: %s\nCopy .env.example to .env and fill in your keys.', env_path);
    end

    env = struct();
    fid = fopen(env_path, 'r');
    cleanup = onCleanup(@() fclose(fid));

    while ~feof(fid)
        line = strtrim(fgetl(fid));

        % Skip empty lines and comments
        if isempty(line) || startsWith(line, '#') || startsWith(line, '%')
            continue;
        end

        % Parse KEY=VALUE
        tokens = split(line, '=', 2);
        if numel(tokens) == 2
            key = strtrim(tokens{1});
            val = strtrim(tokens{2});
            env.(key) = val;
        end
    end
end
