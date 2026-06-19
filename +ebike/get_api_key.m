function key = get_api_key()
%GET_API_KEY Retrieve stored Google Maps API key from MATLAB preferences.
%   key = ebike.get_api_key()
%
%   Returns the API key previously stored with ebike.set_api_key().
%   Errors if no key has been stored yet.
%
%   See also: ebike.set_api_key

    if ~ispref('EBikeToolkit', 'GoogleMapsAPIKey')
        error('ebike:noKey', ...
            ['No API key found. Set it with:\n' ...
             '  ebike.set_api_key(''YOUR_GOOGLE_MAPS_API_KEY'')\n\n' ...
             'Get a key at: https://console.cloud.google.com/apis/credentials']);
    end

    key = string(getpref('EBikeToolkit', 'GoogleMapsAPIKey'));

    if strlength(key) < 10
        error('ebike:invalidKey', 'Stored API key appears invalid. Re-set with ebike.set_api_key().');
    end
end
