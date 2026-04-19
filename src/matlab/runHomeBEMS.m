%% Smart Home Simulation: 7-Day Irradiance, Temperature + Weekend Detection

clc;
disp("🔄 Fetching 7-day solar & temperature forecast for Gummersbach...");

%% === STEP 1: API Request for 7 Days ===
url = "https://api.open-meteo.com/v1/forecast?" + ...
      "latitude=51.0261&longitude=7.5647&" + ...
      "hourly=shortwave_radiation,temperature_2m&" + ...
      "forecast_days=7&timezone=Europe%2FBerlin";

data = webread(url);

%% === STEP 2: Extract Data ===
timestamps = datetime(data.hourly.time, 'InputFormat', 'yyyy-MM-dd''T''HH:mm', 'TimeZone', 'Europe/Berlin');

% ✅ Verify fields exist
disp("✅ Available hourly fields:");
disp(fieldnames(data.hourly));

irradiance = data.hourly.shortwave_radiation(:);
temperature = data.hourly.temperature_2m(:);

% Ensure it's exactly 168 values (7 days x 24 hours)
Irr = irradiance(1:168);
Temp = temperature(1:168);
Time = timestamps(1:168);

% === STEP 3: Weekend Flag ===
weekdayValues = weekday(Time);  % Sunday = 1, Saturday = 7
WeekendFlag = ismember(weekdayValues, [1, 7]);

% === STEP 4: Plot Weekly Irradiance ===
figure;
plot(Time, Irr, '-o');
title("Solar Irradiance Forecast – Next 7 Days");
xlabel("Date & Time");
ylabel("Irradiance (W/m²)");
grid on;
xtickformat('dd-MMM HH:00');
% Convert datetime to hours (0:167)
timeHours = (0:167)';

% Create the proper 168x2 matrix for From Workspace input
IrrInput = [timeHours, Irr];

% Optional: check for NaNs
if any(isnan(Irr))
    error("⚠️ Irradiance data contains NaN. Cannot feed to Simulink.");
end


% === Now Variables Ready ===

disp("✅ Forecast data for 7 days loaded successfully.");
%% === RUN HOUSE SIMULATION INPUT GENERATORS ===
disp("▶️ Running trainHouse1Model.m ...");
run('trainHouse1Model.m');
disp("✅ House 1 input ready.");

disp("▶️ Running trainHouse2Model.m ...");
run('trainHouse2Model.m');
disp("✅ House 2 input ready.");

disp("▶️ Running trainHouse3Model.m ...");
run('trainHouse3Model.m');
disp("✅ House 3 input ready.");

disp("▶️ Running Student_Dorm.m ...");
run('Student_Dorm.m');
disp("✅ Dorm input ready.");


disp("▶️ Running Retail_Store.m ...");
run('Retail_Store.m');
disp("✅ Retail_Store input ready.");

disp("▶️ Running Healthcare_clinic.m ...");
run('Healthcare_clinic.m');
disp("✅ Healthcare_clinic input ready.");

disp("▶️ Running industrial_facility.m ...");
run('industrial_facility.m');
disp("✅ industrial facility input ready.");

disp("▶️ Running commercial_office.m ...");
run('commercial_office.m');
disp("✅ Commercial Office input ready.");

disp("▶️ Running Price.m ...");
run('Price.m');
disp("✅ Commercial Office input ready.");
load("cost.mat")
%% === OPEN FINAL SIMULINK MODEL ===
disp("📂 Opening Final_2.slx in Simulink...");
open_system('Final_2.slx');