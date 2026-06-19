function set_api_key(key)
%SET_API_KEY Store Google Maps API key in MATLAB preferences.
%   ebike.set_api_key('AIzaSy...')
%
%   The key is stored persistently using MATLAB's setpref and persists
%   across sessions. You only need to call this once per machine.

    arguments
        key (1,1) string
    end

    if strlength(key) < 10
        error('ebike:invalidKey', 'API key appears too short. Check your key.');
    end

    setpref('EBikeToolkit', 'GoogleMapsAPIKey', char(key));
    fprintf('API key stored successfully. Use ebike.get_api_key() to retrieve it.\n');
end
