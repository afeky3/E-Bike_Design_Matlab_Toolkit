function elevation = get_elevation(coords)
%GET_ELEVATION Fetch elevation for each coordinate from Open-Topo-Data API.
%   elevation = ebike.get_elevation(coords)
%
%   Input:
%     coords - [Nx2] matrix [latitude, longitude] in degrees
%
%   Output:
%     elevation - [Nx1] vector of elevation (meters above sea level)
%
%   See also: ebike.generate_drive_cycle

    N = size(coords, 1);
    elevation = zeros(N, 1);
    batch_size = 100;
    n_batches = ceil(N / batch_size);

    for b = 1:n_batches
        idx_start = (b - 1) * batch_size + 1;
        idx_end = min(b * batch_size, N);
        batch = coords(idx_start:idx_end, :);

        loc_parts = arrayfun(@(i) sprintf('%.6f,%.6f', batch(i,1), batch(i,2)), ...
                    1:size(batch,1), 'UniformOutput', false);
        loc_str = strjoin(loc_parts, '|');

        url = "https://api.opentopodata.org/v1/mapzen?locations=" + loc_str;

        max_retries = 2;
        for attempt = 1:max_retries
            try
                response = webread(url, weboptions('Timeout', 15));
                for k = 1:length(response.results)
                    elev_val = response.results(k).elevation;
                    if isempty(elev_val) || isnan(elev_val)
                        elev_val = 0;
                    end
                    elevation(idx_start + k - 1) = elev_val;
                end
                break;
            catch ME
                if attempt < max_retries
                    pause(2);
                else
                    warning('ebike:elevationApiFail', ...
                        'Batch %d failed: %s. Using 0m.', b, ME.message);
                    if idx_start > 1 && elevation(idx_start-1) ~= 0
                        elevation(idx_start:idx_end) = elevation(idx_start-1);
                    end
                end
            end
        end

        if b < n_batches
            pause(1.1);
        end
    end
end
