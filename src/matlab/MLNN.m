% -------------------------------------------------------------------------
% household_load_prediction.m  (revision 3)
% -------------------------------------------------------------------------
% Trains a one‑step‑ahead household‑load predictor at 15‑minute resolution.
% The script autodetects whether *Deep Learning Toolbox* is installed:
%   • If **available**  → trains a 1‑hidden‑layer feed‑forward neural net.
%   • If **not available** → falls back to a bagged‑trees regression ensemble, 
%     which ships with Statistics & ML Toolbox.
%
% Features used
%   • Hour of day (0–23)
%   • Previous 15‑min load (kW)
%   • Outdoor temperature (°C)
%   • Weekend flag (0 = weekday, 1 = weekend)
%
% Result is saved to *householdLoadModel.mat* along with μ and σ for
% normalisation so the model can be used in Simulink or standalone code.
% -------------------------------------------------------------------------

%% 0)  File to use ---------------------------------------------------------
csvFile = "D:\Semester 2- Master\Electerical\Synthetic_Household_Load_2024.csv";

%% 1)  Read table with correct variable types -----------------------------
opts = detectImportOptions(csvFile, "VariableNamingRule", "preserve");

% 1‑a)  Ensure Is_Weekend is categorical (will convert later)
if any(strcmpi(opts.VariableNames, "Is_Weekend"))
    opts = setvartype(opts, "Is_Weekend", "categorical");
end

% 1‑b)  Read
rawTbl = readtable(csvFile, opts);

% 1‑c)  Clean / convert types --------------------------------------------
% DateTime → datetime ------------------------------------------------------
if any(strcmp(rawTbl.Properties.VariableNames, "DateTime")) && ~isdatetime(rawTbl.DateTime)
    rawTbl.DateTime = datetime(rawTbl.DateTime, ...
        "InputFormat", "yyyy-MM-dd HH:mm:ss", "TimeZone", "UTC");
end

% Is_Weekend (text/categorical) → logical → double ------------------------
if any(strcmp(rawTbl.Properties.VariableNames, "Is_Weekend"))
    rawTbl.IsWeekend = strcmpi(string(rawTbl.Is_Weekend), "true");
elseif any(strcmp(rawTbl.Properties.VariableNames, "IsWeekend"))
    rawTbl.IsWeekend = logical(rawTbl.IsWeekend);
else
    error("Column Is_Weekend / IsWeekend not found in %s", csvFile);
end
rawTbl.IsWeekend = double(rawTbl.IsWeekend);

%% 2)  Feature engineering -------------------------------------------------
tbl = rawTbl;   % shorter alias

% Hour of day -------------------------------------------------------------
if any(strcmp(tbl.Properties.VariableNames, "Hour"))
    tbl.Hour = hour(tbl.Hour);  % ensure numeric 0‑23
else
    tbl.Hour = hour(tbl.DateTime);
end

% Lagged load -------------------------------------------------------------
tbl.PrevLoad_kW = [tbl.Load_kW(1); tbl.Load_kW(1:end-1)];   % lag‑1

tbl(1,:) = [];   % drop first row (PrevLoad undefined)

%% 3)  Prepare matrices ----------------------------------------------------
featureVars = {'Hour','PrevLoad_kW','Temperature_C','IsWeekend'};
missingVars = setdiff(featureVars, tbl.Properties.VariableNames);
if ~isempty(missingVars)
    error("Missing required columns: %s", strjoin(missingVars, ", "));
end
X = table2array(tbl(:, featureVars));  % predictors
Y = tbl.Load_kW;                      % response

%% 4)  Train / test split --------------------------------------------------
cv = cvpartition(size(X,1), "HoldOut", 0.2);
XTrain = X(training(cv), :);
YTrain = Y(training(cv));
XTest  = X(test(cv), :);
YTest  = Y(test(cv));

%% 5)  Normalisation -------------------------------------------------------
mu    = mean(XTrain, 1);
sigma = std(XTrain, 0, 1);
XTrainN = (XTrain - mu) ./ sigma;
XTestN  = (XTest  - mu) ./ sigma;

%% 6)  Model training (NN if possible, else ensemble) ---------------------
useNN = license('test', 'Neural_Network_Toolbox');

if useNN
    % ------------------- Feed‑forward neural network ---------------------
    hiddenLayerSize = 20;              % tweak as needed
    net = fitnet(hiddenLayerSize, "trainlm");
    net.performFcn = "mse";

    [net, tr] = train(net, XTrainN', YTrain'); %#ok<NASGU,ASGLU>

    modelType = "NeuralNet";

    % Predictions ---------------------------------------------------------
    YPredTrain = net(XTrainN');
    YPredTest  = net(XTestN');
else
    % ------------- Bagged‑trees ensemble (Statistics & ML TB) ------------
    t = templateTree('MinLeafSize', 5);
    net = fitrensemble(XTrainN, YTrain, ...
        'Method', 'Bag', 'NumLearningCycles', 100, 'Learners', t);

    modelType = "Ensemble";

    % Predictions ---------------------------------------------------------
    YPredTrain = predict(net, XTrainN);
    YPredTest  = predict(net, XTestN);
end

%% 7)  Performance metrics -------------------------------------------------
trainRMSE = rms(YPredTrain' - YTrain);
testRMSE  = rms(YPredTest'  - YTest);

fprintf("Model type : %s\n", modelType);
fprintf("Train RMSE : %.3f kW\n", trainRMSE);
fprintf("Test  RMSE : %.3f kW\n", testRMSE);

%% 8)  Save model + scaling params ----------------------------------------
save("householdLoadModel.mat", "net", "mu", "sigma", "modelType");

fprintf("Model saved to householdLoadModel.mat (includes μ/σ).\n");
