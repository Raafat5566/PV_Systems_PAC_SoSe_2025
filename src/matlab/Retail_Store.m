%% === STEP 1: CONFIGURATION ===
startDate = datetime('tomorrow');  % Automatically get tomorrow's date
nDays = 7;  % Number of days to simulate

% Load 2024 historical data for House 5 (Retail Store)
data2024 = readtable('retail_store_load_2024_smoothed.csv');
data2024.Date = datetime(data2024.Date);  % Ensure datetime format

%% === STEP 2: FEATURE ENGINEERING ===
timeParts = split(data2024.Time, ':');
data2024.Hour = str2double(timeParts(:,1));
data2024.PreviousLoad = [NaN; data2024.Load_kW(1:end-1)];

if iscell(data2024.Is_Weekend)
    data2024.Is_Weekend = strcmp(data2024.Is_Weekend, 'True');
end
data2024.Is_Weekend = double(data2024.Is_Weekend);

data2024 = rmmissing(data2024);  % Remove rows with missing values

features = {'Hour', 'PreviousLoad', 'Temperature_C', 'Is_Weekend'};
response = 'Load_kW';

%% === STEP 3: TRAIN MODEL ===
model = fitrnet(data2024(:, features), data2024.(response), ...
    'LayerSizes', 10, 'Standardize', true);

%% === STEP 4: SAVE MODEL ===
saveLearnerForCoder(model, 'loadNNModel5');
disp("✅ Trained and saved model for House 5 as 'loadNNModel5.mat'");

%% === STEP 5: PREPARE FORECAST INPUTS ===
InputStructArray = repmat(struct( ...
    'HourInput5', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'PrevLoadInput5', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'TempInput5', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'WeekendInput5', struct('time', [], 'signals', struct('values', [], 'dimensions', [])) ...
), nDays, 1);

for i = 1:nDays
    targetDate = startDate + days(i - 1);
    targetDateStr = datestr(targetDate, 'yyyy-mm-dd');
    previousDate2024 = targetDate - calyears(1);

    % --- Get Previous Load (from 2024)
    prevDayData = data2024(data2024.Date == previousDate2024, :);
    if height(prevDayData) ~= 24
        error("❌ Missing 24-hour load for %s", datestr(previousDate2024));
    end
    prevLoad = prevDayData.Load_kW;

    % --- Get Temperature Forecast (Open-Meteo)
    url = sprintf(['https://api.open-meteo.com/v1/forecast?', ...
        'latitude=51.0261&longitude=7.5647&hourly=temperature_2m&', ...
        'start_date=%s&end_date=%s&timezone=Europe%%2FBerlin'], ...
        targetDateStr, targetDateStr);
    forecast = webread(url);
    temp = forecast.hourly.temperature_2m(1:24);

    % --- Create Hour + Weekend Flag
    HourInputValues = (0:23)';
    isWeekend = ismember(weekday(targetDate), [1 7]);
    WeekendFlag = repmat(double(isWeekend), 24, 1);

    % --- Assign to structured array
    InputStructArray(i).HourInput5.time = HourInputValues;
    InputStructArray(i).HourInput5.signals.values = HourInputValues;
    InputStructArray(i).HourInput5.signals.dimensions = 1;

    InputStructArray(i).PrevLoadInput5.time = HourInputValues;
    InputStructArray(i).PrevLoadInput5.signals.values = prevLoad;
    InputStructArray(i).PrevLoadInput5.signals.dimensions = 1;

    InputStructArray(i).TempInput5.time = HourInputValues;
    InputStructArray(i).TempInput5.signals.values = temp(:);
    InputStructArray(i).TempInput5.signals.dimensions = 1;

    InputStructArray(i).WeekendInput5.time = HourInputValues;
    InputStructArray(i).WeekendInput5.signals.values = WeekendFlag;
    InputStructArray(i).WeekendInput5.signals.dimensions = 1;

    fprintf("✅ Prepared inputs for %s\n", targetDateStr);
end

%% === STEP 6: MERGE INTO 168-HOUR SIGNALS ===
fullTime = (0:167)';

HourAll = [];
PrevLoadAll = [];
TempAll = [];
WeekendAll = [];

for i = 1:nDays
    HourAll = [HourAll; InputStructArray(i).HourInput5.signals.values];
    PrevLoadAll = [PrevLoadAll; InputStructArray(i).PrevLoadInput5.signals.values];
    TempAll = [TempAll; InputStructArray(i).TempInput5.signals.values];
    WeekendAll = [WeekendAll; InputStructArray(i).WeekendInput5.signals.values];
end

% Simulink-compatible signal variables
HourInput5.time = fullTime;
HourInput5.signals.values = mod(HourAll, 24);  % Wrap to 0–23
HourInput5.signals.dimensions = 1;

PrevLoadInput5.time = fullTime;
PrevLoadInput5.signals.values = PrevLoadAll;
PrevLoadInput5.signals.dimensions = 1;

TempInput5.time = fullTime;
TempInput5.signals.values = TempAll;
TempInput5.signals.dimensions = 1;

WeekendInput5.time = fullTime;
WeekendInput5.signals.values = WeekendAll;
WeekendInput5.signals.dimensions = 1;

disp("✅ All 168-hour input signals for House 5 (Retail Store) are ready for Simulink.");
