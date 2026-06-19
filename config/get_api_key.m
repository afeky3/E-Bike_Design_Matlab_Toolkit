function key = get_api_key()
%GET_API_KEY Return Google Maps API key from .env file.

    env = load_env();

    if ~isfield(env, 'GOOGLE_MAPS_API_KEY')
        error('get_api_key:missing', 'GOOGLE_MAPS_API_KEY not found in config/.env');
    end

    key = env.GOOGLE_MAPS_API_KEY;

    if strcmp(key, 'YOUR_KEY_HERE')
        error('get_api_key:notSet', ...
            'Please edit config/.env and replace YOUR_KEY_HERE with your Google Maps API key.');
    end
end
