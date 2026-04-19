function irradiance = getGummersbachSolar()
    % Latitude and Longitude of Am Sandberg, Gummersbach
    lat = 51.0261;
    lon = 7.5647;

    % Open-Meteo API URL
    url = sprintf(['https://api.open-meteo.com/v1/forecast?', ...
                   'latitude=%.4f&longitude=%.4f&hourly=shortwave_radiation&timezone=auto'], ...
                   lat, lon);

    % Fetch data from Open-Meteo API
    data = webread(url);

    % Extract hourly irradiance forecast
    irradiance = data.hourly.shortwave_radiation;
end