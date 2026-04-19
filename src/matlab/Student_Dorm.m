%% === STEP 1: CONFIGURATION ===
startDate = datetime('tomorrow');  % Forecast starts tomorrow
nDays = 7;  % Number of forecast days

% Load 2024 historical data (Student Dorm)
data2024 = readtable('student_dorm_load_2024_12apt_3students_smoothed.csv');
data2024.Date = datetime(data2024.Date);  % Ensure proper datetime format

%% === STEP 2: FEATURE ENGINEERING ===
timeParts = split(data2024.Time, ':');
data2024.Hour = str2double(timeParts(:,1));
data2024.PreviousLoad = [NaN; data2024.Load_kW(1:end-1)];

if iscell(data2024.Is_Weekend)
    data2024.Is_Weekend = strcmp(data2024.Is_Weekend, 'True');
end
data2024.Is_Weekend = double(data2024.Is_Weekend);

data2024 = rmmissing(data2024);  % Remove any rows with NaN

features = {'Hour', 'PreviousLoad', 'Temperature_C', 'Is_Weekend'};
response = 'Load_kW';

%% === STEP 3: MODEL TRAINING ===
model = fitrnet(data2024(:, features), data2024.(response), ...
    'LayerSizes', 10, 'Standardize', true);

%% === STEP 4: SAVE TRAINED MODEL ===
saveLearnerForCoder(model, 'loadNNModel4');
disp("✅ Trained and saved model for House 4 as 'loadNNModel4.mat'");

%% === STEP 5: FORECAST INPUT PREPARATION ===
InputStructArray = repmat(struct( ...
    'HourInput4', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'PrevLoadInput4', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'TempInput4', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'WeekendInput4', struct('time', [], 'signals', struct('values', [], 'dimensions', [])) ...
), nDays, 1);

for i = 1:nDays
    targetDate = startDate + days(i - 1);
    targetDateStr = datestr(targetDate, 'yyyy-mm-dd');
    previousDate2024 = targetDate - calyears(1);

    % Load from last year's data
    prevDayData = data2024(data2024.Date == previousDate2024, :);
    if height(prevDayData) ~= 24
        error("❌ Missing 24-hour load for %s", datestr(previousDate2024));
    end
    prevLoad = prevDayData.Load_kW;

    % Forecast temperature using Open-Meteo
    url = sprintf(['https://api.open-meteo.com/v1/forecast?', ...
        'latitude=51.0261&longitude=7.5647&hourly=temperature_2m&', ...
        'start_date=%s&end_date=%s&timezone=Europe%%2FBerlin'], ...
        targetDateStr, targetDateStr);
    forecast = webread(url);
    temp = forecast.hourly.temperature_2m(1:24);

    % Prepare hourly time and weekend flag
    HourInputValues = (0:23)';
    isWeekend = ismember(weekday(targetDate), [1 7]);
    WeekendFlag = repmat(double(isWeekend), 24, 1);

    % Fill structured array
    InputStructArray(i).HourInput4.time = HourInputValues;
    InputStructArray(i).HourInput4.signals.values = HourInputValues;
    InputStructArray(i).HourInput4.signals.dimensions = 1;

    InputStructArray(i).PrevLoadInput4.time = HourInputValues;
    InputStructArray(i).PrevLoadInput4.signals.values = prevLoad;
    InputStructArray(i).PrevLoadInput4.signals.dimensions = 1;

    InputStructArray(i).TempInput4.time = HourInputValues;
    InputStructArray(i).TempInput4.signals.values = temp(:);
    InputStructArray(i).TempInput4.signals.dimensions = 1;

    InputStructArray(i).WeekendInput4.time = HourInputValues;
    InputStructArray(i).WeekendInput4.signals.values = WeekendFlag;
    InputStructArray(i).WeekendInput4.signals.dimensions = 1;

    fprintf("✅ Prepared inputs for %s\n", targetDateStr);
end

%% === STEP 6: MERGE INTO 168-HOUR SIMULINK SIGNALS ===
fullTime = (0:167)';

HourAll = [];
PrevLoadAll = [];
TempAll = [];
WeekendAll = [];

for i = 1:nDays
    HourAll = [HourAll; InputStructArray(i).HourInput4.signals.values];
    PrevLoadAll = [PrevLoadAll; InputStructArray(i).PrevLoadInput4.signals.values];
    TempAll = [TempAll; InputStructArray(i).TempInput4.signals.values];
    WeekendAll = [WeekendAll; InputStructArray(i).WeekendInput4.signals.values];
end

HourInput4.time = fullTime;
HourInput4.signals.values = mod(HourAll, 24);
HourInput4.signals.dimensions = 1;

PrevLoadInput4.time = fullTime;
PrevLoadInput4.signals.values = PrevLoadAll;
PrevLoadInput4.signals.dimensions = 1;

TempInput4.time = fullTime;
TempInput4.signals.values = TempAll;
TempInput4.signals.dimensions = 1;

WeekendInput4.time = fullTime;
WeekendInput4.signals.values = WeekendAll;
WeekendInput4.signals.dimensions = 1;

disp("✅ All 168-hour input signals for House 4 are ready for Simulink.");
