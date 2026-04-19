function fetch_and_plot_prices()
    % Constants
    api_url = 'https://api.energy-charts.info/price';
    bid_zone = 'DE-LU';
    berlin_tz = 'Europe/Berlin';

    % Current local datetime
    now_local = datetime('now', 'TimeZone', berlin_tz);

    % Time window: 7 days before today to tomorrow
    start_local = dateshift(now_local, 'start', 'day') - days(6);
    end_local = dateshift(now_local, 'start', 'day') + days(1);

    % Convert to UTC for API
    start_utc = datetime(start_local, 'TimeZone', 'UTC');
    end_utc = datetime(end_local, 'TimeZone', 'UTC');

    start_str = datestr(start_utc, 'yyyy-mm-ddTHH:MM:SSZ');
    end_str = datestr(end_utc, 'yyyy-mm-ddTHH:MM:SSZ');

    % Build URL
    url = sprintf('%s?bzn=%s&start=%s&end=%s', api_url, bid_zone, start_str, end_str);

    % Call API
    raw = webread(url);

    % Parse and convert times/prices
    times_utc = datetime([raw.unix_seconds], 'ConvertFrom', 'posixtime', 'TimeZone', 'UTC');
    prices_MWh = [raw.price];
    times_local = datetime(times_utc, 'TimeZone', berlin_tz);
    prices_kWh = prices_MWh / 1000;

    % Shift time by +7 days for plotting
    shifted_times = times_local + days(7);

    % Plot
    figure('Color', 'w', 'Position', [100 100 1200 500]);
    plot(shifted_times, prices_kWh, '-o', 'Color', 'b', 'MarkerSize', 2, 'LineWidth', 1);
    grid on;
    xlabel('Date & Time');
    ylabel('Price (EUR/kWh)');
    title('7-Day Hourly Electricity Prices');
    xtickformat('yyyy-MM-dd HH:mm');
    xtickangle(45);

    % Add statistics
    avg_price = mean(prices_kWh);
    yline(avg_price, 'r--', sprintf('7-Day Average: %.4f EUR/kWh', avg_price), ...
        'LabelVerticalAlignment', 'bottom', 'Alpha', 0.7);

    legend('Price', 'Location', 'best');
    box on;
end
