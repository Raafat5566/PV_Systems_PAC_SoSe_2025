%% === STEP 1: CONFIGURATION ===
startDate = datetime('tomorrow');  % Forecast starts tomorrow
nDays = 7;  % Number of forecast days

% Load historical 2024 data
data2024 = readtable('german_household_load_2024_House3_efficient_smoothed.csv');
data2024.Date = datetime(data2024.Date);  % Ensure proper datetime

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

%% === STEP 4: SAVE MODEL FOR DEPLOYMENT ===
saveLearnerForCoder(model, 'loadNNModel3');
disp("✅ Trained and saved model for House 3 as 'loadNNModel3.mat'");

%% === STEP 5: PREPARE FORECAST INPUTS ===
InputStructArray = repmat(struct( ...
    'HourInput3', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'PrevLoadInput3', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'TempInput3', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'WeekendInput3', struct('time', [], 'signals', struct('values', [], 'dimensions', [])) ...
), nDays, 1);

for i = 1:nDays
    targetDate = startDate + days(i - 1);
    targetDateStr = datestr(targetDate, 'yyyy-mm-dd');
    previousDate2024 = targetDate - calyears(1);

    % Get 2024 load data for same day last year
    prevDayData = data2024(data2024.Date == previousDate2024, :);
    if height(prevDayData) ~= 24
        error("❌ Missing 24-hour data for %s", datestr(previousDate2024));
    end
    prevLoad = prevDayData.Load_kW;

    % Get temperature forecast
    url = sprintf(['https://api.open-meteo.com/v1/forecast?', ...
        'latitude=51.0261&longitude=7.5647&hourly=temperature_2m&', ...
        'start_date=%s&end_date=%s&timezone=Europe%%2FBerlin'], ...
        targetDateStr, targetDateStr);
    forecast = webread(url);
    temp = forecast.hourly.temperature_2m(1:24);

    % Define time and weekend flag
    HourInputValues = (0:23)';
    isWeekend = ismember(weekday(targetDate), [1 7]);
    WeekendFlag = repmat(double(isWeekend), 24, 1);

    % Fill input struct
    InputStructArray(i).HourInput3.time = HourInputValues;
    InputStructArray(i).HourInput3.signals.values = HourInputValues;
    InputStructArray(i).HourInput3.signals.dimensions = 1;

    InputStructArray(i).PrevLoadInput3.time = HourInputValues;
    InputStructArray(i).PrevLoadInput3.signals.values = prevLoad;
    InputStructArray(i).PrevLoadInput3.signals.dimensions = 1;

    InputStructArray(i).TempInput3.time = HourInputValues;
    InputStructArray(i).TempInput3.signals.values = temp(:);
    InputStructArray(i).TempInput3.signals.dimensions = 1;

    InputStructArray(i).WeekendInput3.time = HourInputValues;
    InputStructArray(i).WeekendInput3.signals.values = WeekendFlag;
    InputStructArray(i).WeekendInput3.signals.dimensions = 1;

    fprintf("✅ Prepared inputs for %s\n", targetDateStr);
end

%% === STEP 6: MERGE INPUTS FOR 7-DAY SIMULINK INPUTS ===
fullTime = (0:167)';
HourAll = [];
PrevLoadAll = [];
TempAll = [];
WeekendAll = [];

for i = 1:nDays
    HourAll = [HourAll; InputStructArray(i).HourInput3.signals.values];
    PrevLoadAll = [PrevLoadAll; InputStructArray(i).PrevLoadInput3.signals.values];
    TempAll = [TempAll; InputStructArray(i).TempInput3.signals.values];
    WeekendAll = [WeekendAll; InputStructArray(i).WeekendInput3.signals.values];
end

HourInput3.time = fullTime;
HourInput3.signals.values = mod(HourAll, 24);
HourInput3.signals.dimensions = 1;

PrevLoadInput3.time = fullTime;
PrevLoadInput3.signals.values = PrevLoadAll;
PrevLoadInput3.signals.dimensions = 1;

TempInput3.time = fullTime;
TempInput3.signals.values = TempAll;
TempInput3.signals.dimensions = 1;

WeekendInput3.time = fullTime;
WeekendInput3.signals.values = WeekendAll;
WeekendInput3.signals.dimensions = 1;

disp("✅ All 168-hour input signals for House 3 are ready for Simulink.");
