
function y = predictLoad_H2(hour, prevLoad, temp, weekend)
%#codegen

% Pre-define fixed-size scalar output
y = 0.0;

% Load neural network model
persistent model
if isempty(model)
    model = loadLearnerForCoder('loadNNModel_H2');  % Unique model per house
end

% Combine inputs into a table
features = table(hour, prevLoad, temp, weekend, ...
    'VariableNames', {'Hour', 'PreviousLoad', 'Temperature_C', 'Is_Weekend'});

% Predict and force scalar output
ypred = predict(model, features);
y = ypred(1);  % Extract the scalar value explicitly
