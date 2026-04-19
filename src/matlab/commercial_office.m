%% === STEP 1: CONFIGURATION ===
startDate = datetime('tomorrow');  % Forecast starts tomorrow
nDays = 7;  % Number of forecast days

% Load 2024 data for House 8 (Commercial Office)
data2024 = readtable('commercial_office_load_2024_smoothed.csv');
data2024.Date = datetime(data2024.Date);  % Ensure datetime format

%% === STEP 2: FEATURE ENGINEERING ===
timeParts = split(data2024.Time, ':');
data2024.Hour = str2double(timeParts(:,1));
data2024.PreviousLoad = [NaN; data2024.Load_kW(1:end-1)];

if iscell(data2024.Is_Weekend)
    data2024.Is_Weekend = strcmp(data2024.Is_Weekend, 'True');
end
data2024.Is_Weekend = double(data2024.Is_Weekend);

data2024 = rmmissing(data2024);  % Drop rows with NaN

features = {'Hour', 'PreviousLoad', 'Temperature_C', 'Is_Weekend'};
response = 'Load_kW';

%% === STEP 3: MODEL TRAINING ===
model = fitrnet(data2024(:, features), data2024.(response), ...
    'LayerSizes', 10, 'Standardize', true);

%% === STEP 4: SAVE TRAINED MODEL ===
saveLearnerForCoder(model, 'loadNNModel8');
disp("✅ Trained and saved model for House 8 as 'loadNNModel8.mat'");

%% === STEP 5: FORECAST INPUT PREPARATION ===
InputStructArray = repmat(struct( ...
    'HourInput8', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'PrevLoadInput8', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'TempInput8', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'WeekendInput8', struct('time', [], 'signals', struct('values', [], 'dimensions', [])) ...
), nDays, 1);

for i = 1:nDays
    targetDate = startDate + days(i - 1);
    targetDateStr = datestr(targetDate, 'yyyy-mm-dd');
    previousDate2024 = targetDate - calyears(1);

    % Load previous load from last year's data
    prevDayData = data2024(data2024.Date == previousDate2024, :);
    if height(prevDayData) ~= 24
        error("❌ Missing 24-hour load for %s", datestr(previousDate2024));
    end
    prevLoad = prevDayData.Load_kW;

    % Get temperature forecast from Open-Meteo
    url = sprintf(['https://api.open-meteo.com/v1/forecast?', ...
        'latitude=51.0261&longitude=7.5647&hourly=temperature_2m&', ...
        'start_date=%s&end_date=%s&timezone=Europe%%2FBerlin'], ...
        targetDateStr, targetDateStr);
    forecast = webread(url);
    temp = forecast.hourly.temperature_2m(1:24);

    % Hour and weekend flag
    HourInputValues = (0:23)';
    isWeekend = ismember(weekday(targetDate), [1 7]);
    WeekendFlag = repmat(double(isWeekend), 24, 1);

    % Fill structured array
    InputStructArray(i).HourInput8.time = HourInputValues;
    InputStructArray(i).HourInput8.signals.values = HourInputValues;
    InputStructArray(i).HourInput8.signals.dimensions = 1;

    InputStructArray(i).PrevLoadInput8.time = HourInputValues;
    InputStructArray(i).PrevLoadInput8.signals.values = prevLoad;
    InputStructArray(i).PrevLoadInput8.signals.dimensions = 1;

    InputStructArray(i).TempInput8.time = HourInputValues;
    InputStructArray(i).TempInput8.signals.values = temp(:);
    InputStructArray(i).TempInput8.signals.dimensions = 1;

    InputStructArray(i).WeekendInput8.time = HourInputValues;
    InputStructArray(i).WeekendInput8.signals.values = WeekendFlag;
    InputStructArray(i).WeekendInput8.signals.dimensions = 1;

    fprintf("✅ Prepared inputs for %s\n", targetDateStr);
end

%% === STEP 6: MERGE INTO 168-HOUR SIMULINK SIGNALS ===
fullTime = (0:167)';

HourAll = [];
PrevLoadAll = [];
TempAll = [];
WeekendAll = [];

for i = 1:nDays
    HourAll = [HourAll; InputStructArray(i).HourInput8.signals.values];
    PrevLoadAll = [PrevLoadAll; InputStructArray(i).PrevLoadInput8.signals.values];
    TempAll = [TempAll; InputStructArray(i).TempInput8.signals.values];
    WeekendAll = [WeekendAll; InputStructArray(i).WeekendInput8.signals.values];
end

% Simulink-compatible signal structs
HourInput8.time = fullTime;
HourInput8.signals.values = mod(HourAll, 24);
HourInput8.signals.dimensions = 1;

PrevLoadInput8.time = fullTime;
PrevLoadInput8.signals.values = PrevLoadAll;
PrevLoadInput8.signals.dimensions = 1;

TempInput8.time = fullTime;
TempInput8.signals.values = TempAll;
TempInput8.signals.dimensions = 1;

WeekendInput8.time = fullTime;
WeekendInput8.signals.values = WeekendAll;
WeekendInput8.signals.dimensions = 1;

disp("✅ All 168-hour input signals for House 8 (Commercial Office) are ready for Simulink.");
