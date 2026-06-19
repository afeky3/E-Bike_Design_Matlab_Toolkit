function coords = decode_polyline(encoded_str)
%DECODE_POLYLINE Decode a Google Maps encoded polyline to [lat, lon] array.
%   coords = ebike.decode_polyline(encoded_str)
%
%   Input:
%     encoded_str - Google Maps encoded polyline string
%
%   Output:
%     coords - [Nx2] matrix with columns [latitude, longitude]
%
%   See also: ebike.get_route

    index = 1;
    lat = 0;
    lon = 0;
    n = length(encoded_str);

    est_points = max(10, floor(n / 5));
    coords = zeros(est_points, 2);
    count = 0;

    while index <= n
        [lat_change, index] = decode_next(encoded_str, index, n);
        if isnan(lat_change), break; end
        lat = lat + lat_change;

        if index > n, break; end
        [lon_change, index] = decode_next(encoded_str, index, n);
        if isnan(lon_change), break; end
        lon = lon + lon_change;

        count = count + 1;
        if count > size(coords,1)
            coords = [coords; zeros(est_points, 2)]; %#ok<AGROW>
        end
        coords(count, :) = [lat / 1e5, lon / 1e5];
    end

    coords = coords(1:count, :);
end

function [value, index] = decode_next(encoded_str, index, n)
    result = 0;
    shift = 0;

    while index <= n
        b = double(encoded_str(index)) - 63;
        index = index + 1;
        result = bitor(result, bitshift(bitand(b, 31), shift));
        shift = shift + 5;
        if b < 32
            break;
        end
    end

    if shift == 0
        value = NaN;
        return;
    end

    if bitand(result, 1)
        value = -bitshift(result + 1, -1);
    else
        value = bitshift(result, -1);
    end
end
