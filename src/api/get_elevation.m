function elevation = get_elevation(coords)
%GET_ELEVATION Fetch elevation for each coordinate from Open-Topo-Data API.
%   elevation = get_elevation(coords)
%
%   Input:
%     coords - [N×2] matrix [latitude, longitude] in degrees
%
%   Output:
%     elevation - [N×1] vector of elevation (meters above sea level)

    N = size(coords, 1);
    elevation = zeros(N, 1);
    batch_size = 100;
    n_batches = ceil(N / batch_size);

    for b = 1:n_batches
        idx_start = (b - 1) * batch_size + 1;
        idx_end = min(b * batch_size, N);
        batch = coords(idx_start:idx_end, :);

        % Build location string: "lat1,lon1|lat2,lon2|..."
        loc_parts = arrayfun(@(i) sprintf('%.6f,%.6f', batch(i,1), batch(i,2)), ...
                    1:size(batch,1), 'UniformOutput', false);
        loc_str = strjoin(loc_parts, '|');

        url = "https://api.opentopodata.org/v1/mapzen?locations=" + loc_str;

        max_retries = 2;
        success = false;
        for attempt = 1:max_retries
            try
                response = webread(url, weboptions('Timeout', 15));
                for k = 1:length(response.results)
                    elev_val = response.results(k).elevation;
                    if isempty(elev_val) || isnan(elev_val)
                        elev_val = 0;
                        warning('get_elevation:missingPoint', ...
                            'Point %d has no elevation data — using 0m.', idx_start+k-1);
                    end
                    elevation(idx_start + k - 1) = elev_val;
                end
                success = true;
                break;
            catch ME
                if attempt < max_retries
                    pause(2);
                else
                    warning('get_elevation:apiFail', ...
                        'Batch %d failed after %d attempts: %s. Using interpolated/0m.', ...
                        b, max_retries, ME.message);
                    if idx_start > 1 && elevation(idx_start-1) ~= 0
                        elevation(idx_start:idx_end) = elevation(idx_start-1);
                    end
                end
            end
        end

        % Rate limit: 1 request per second
        if b < n_batches
            pause(1.1);
        end
    end
end
