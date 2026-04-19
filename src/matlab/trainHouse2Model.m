%% === STEP 1: Configuration ===
startDate = datetime('tomorrow');  % Forecast starting tomorrow
nDays = 7;  % Number of days to predict
data2024 = readtable('german_household_load_2024_House2_large_smoothed.csv');
data2024.Date = datetime(data2024.Date);  % Ensure datetime type

%% === STEP 2: Feature Engineering for Model Training ===
timeParts = split(data2024.Time, ':');
data2024.Hour = str2double(timeParts(:,1));
data2024.PreviousLoad = [NaN; data2024.Load_kW(1:end-1)];

if iscell(data2024.Is_Weekend)
    data2024.Is_Weekend = strcmp(data2024.Is_Weekend, 'True');
end
data2024.Is_Weekend = double(data2024.Is_Weekend);

data2024 = rmmissing(data2024);  % Remove missing rows

features = {'Hour', 'PreviousLoad', 'Temperature_C', 'Is_Weekend'};
response = 'Load_kW';

% === STEP 3: Train Neural Network Model ===
model = fitrnet(data2024(:, features), data2024.(response), ...
    'LayerSizes', 10, 'Standardize', true);

% === STEP 4: Save Trained Model for Simulink ===
saveLearnerForCoder(model, 'loadNNModel2');

disp("✅ Model training complete and saved as 'loadNNModel2.mat'");

%% === STEP 5: Prepare Forecast Input Structs for Next 7 Days ===
InputStructArray = repmat(struct( ...
    'HourInput2', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'PrevLoadInput2', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'TempInput2', struct('time', [], 'signals', struct('values', [], 'dimensions', [])), ...
    'WeekendInput2', struct('time', [], 'signals', struct('values', [], 'dimensions', [])) ...
), nDays, 1);

for i = 1:nDays
    targetDate = startDate + days(i - 1);
    targetDateStr = datestr(targetDate, 'yyyy-mm-dd');
    previousDate2024 = targetDate - calyears(1);

    prevDayData = data2024(data2024.Date == previousDate2024, :);
    if height(prevDayData) ~= 24
        error("❌ Missing 24-hour data for %s", datestr(previousDate2024));
    end
    prevLoad = prevDayData.Load_kW;

    % Get temperature forecast from Open-Meteo
    url = sprintf(['https://api.open-meteo.com/v1/forecast?', ...
        'latitude=51.0261&longitude=7.5647&hourly=temperature_2m&', ...
        'start_date=%s&end_date=%s&timezone=Europe%%2FBerlin'], ...
        targetDateStr, targetDateStr);
    forecast = webread(url);
    temp = forecast.hourly.temperature_2m(1:24);

    HourInputValues = (0:23)';
    isWeekend = ismember(weekday(targetDate), [1 7]);
    WeekendFlag = repmat(double(isWeekend), 24, 1);

    InputStructArray(i).HourInput2.time = HourInputValues;
    InputStructArray(i).HourInput2.signals.values = HourInputValues;
    InputStructArray(i).HourInput2.signals.dimensions = 1;

    InputStructArray(i).PrevLoadInput2.time = HourInputValues;
    InputStructArray(i).PrevLoadInput2.signals.values = prevLoad;
    InputStructArray(i).PrevLoadInput2.signals.dimensions = 1;

    InputStructArray(i).TempInput2.time = HourInputValues;
    InputStructArray(i).TempInput2.signals.values = temp(:);
    InputStructArray(i).TempInput2.signals.dimensions = 1;

    InputStructArray(i).WeekendInput2.time = HourInputValues;
    InputStructArray(i).WeekendInput2.signals.values = WeekendFlag;
    InputStructArray(i).WeekendInput2.signals.dimensions = 1;

    fprintf("✅ Prepared inputs for %s\n", targetDateStr);
end

%% === STEP 6: Combine All 7 Days into Single Signal for Simulink ===
fullTime = (0:167)';
HourAll = [];
PrevLoadAll = [];
TempAll = [];
WeekendAll = [];

for i = 1:nDays
    HourAll = [HourAll; InputStructArray(i).HourInput2.signals.values];
    PrevLoadAll = [PrevLoadAll; InputStructArray(i).PrevLoadInput2.signals.values];
    TempAll = [TempAll; InputStructArray(i).TempInput2.signals.values];
    WeekendAll = [WeekendAll; InputStructArray(i).WeekendInput2.signals.values];
end

HourInput2.time = fullTime;
HourInput2.signals.values = mod(HourAll, 24);
HourInput2.signals.dimensions = 1;

PrevLoadInput2.time = fullTime;
PrevLoadInput2.signals.values = PrevLoadAll;
PrevLoadInput2.signals.dimensions = 1;

TempInput2.time = fullTime;
TempInput2.signals.values = TempAll;
TempInput2.signals.dimensions = 1;

WeekendInput2.time = fullTime;
WeekendInput2.signals.values = WeekendAll;
WeekendInput2.signals.dimensions = 1;

disp("✅ All 168-hour input signals for House 2 are ready for Simulink.");
