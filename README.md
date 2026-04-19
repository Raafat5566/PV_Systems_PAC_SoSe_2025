# Simulation-Based Analysis of PV Systems: Prediction and Optimization

## Task Definition and Project Purpose

This project was developed for PAC Concept SoSe 2025 to study residential and neighborhood PV integration from both technical and grid-operation perspectives.

Task statement (assignment basis):

> For electrical energy systems, the installation of photovoltaic (PV) systems is crucial and more and more houses are equipped with residential rooftop PV. These installations can be difficult to understand from the electricity grids perspective as they typically have a non-deterministic energy production that is heavily dependent on local weather conditions, energy consumption, tariffs and so on. On the other hand, local decentralized systems with production and storage facilities allow DSOs to utilize flexibility by interaction with the prosumers. In this regard, you should develop a Simulink environment to take the following use-cases into account. You should consider a residential PV-system for your simulations, i.e. approximately of 20 kWp power per unit. In a subsequent simulation, several of these residential systems are combined to a neighborhood-system.

Project purpose:

- Build a simulation environment that models weather-driven PV generation, demand uncertainty, storage behavior, and tariff-aware operation.
- Evaluate how prosumer-level and neighborhood-level coordination can reduce grid dependence, lower emissions, and improve economic performance.

Primary references:

- Task files in `docs/task-definition/`
- Submitted report in `docs/paper/Simulation_Based_Analysis_of_PV_Systems_MAIT.pdf`

## Simulation Use-Cases (from PAC task)

The implementation addresses the required use-cases in two scales:

1. Residential PV unit simulation (~20 kWp scale):

- PV generation depends on local irradiance/weather.
- Building load varies by user profile and operating pattern.
- Local battery and tariff signals affect charge/discharge decisions.

2. Neighborhood system simulation (multiple residential/commercial units):

- Multiple prosumer units are aggregated in one Simulink environment.
- Energy exchange with the grid is managed at system level.
- Flexibility potential for DSOs is evaluated through coordinated operation.

## What We Implemented (Section II: Simulation Framework)

Based on Section II of the report, the final framework includes:

- PV system model:

  - AC PV output calculation using panel rating, irradiance, and inverter efficiency.
  - String-level PV representation and practical derating assumptions.
- Weather data processing:

  - Irradiance and temperature processing pipeline.
  - Forecast integration from Open-Meteo API for operational prediction.
- Multi-building load modeling and energy-flow analysis:

  - Eight building categories (households, dorm, office, clinic, retail, industrial).
  - Synthetic profile characterization with weekday/weekend behavior.
  - Hourly energy flow split into self-consumption, grid export, and grid import.
- Neural-network forecasting layer:

  - Feedforward regressor (10 hidden neurons) trained on 2024 hourly data.
  - Features: hour, previous load, temperature, weekend indicator.
  - 168-hour forecast preparation for Simulink execution.
- End-to-end analysis framework:

  - Solar-resource analysis, load characterization, PV production modeling.
  - KPI evaluation (self-consumption, autarky, coverage ratio).
  - Seasonal and system-level performance assessment.

## Results Summary (Section IV: Results and Discussion)

The report Section IV shows the following key outcomes:

### 1) Load prediction performance

- MAE: 0.074 kW
- RMSE: 0.096 kW
- Result: high-accuracy short-term forecasting suitable for simulation and dispatch studies.

### 2) CO2 avoidance impact (8-unit simulation)

- Total CO2 avoided over 7 days: 693.76 kg
- Annualized estimate: 36.16 tonnes CO2
- Strongest contributor: Industrial Facility profile
- Interpretation: coordinated PV + storage + forecasted operation provides meaningful decarbonization potential.

### 3) PV utilization and energy independence

- Self-consumption ratio range: 37.9% to 71.6%
- Average self-consumption across systems: 52.5%
- Average autarky: 15.2%
- Residential profiles generally achieved higher direct PV utilization than larger commercial/industrial profiles.

### 4) Economic outcomes

- Simple payback range: 11.4 to 13.2 years
- Reported total annual economic gain: approximately EUR 4,000 to EUR 5,500
- Additional optimization effect: around 0.7-year payback improvement with tariff-aware battery operation.

Overall conclusion from Section IV:

- The integrated PV + forecast + storage framework is technically effective, environmentally beneficial, and economically viable under the modeled assumptions.

## Main Workflow

1. Prepare weather and irradiance signals (`runHomeBEMS.m`).
2. Train and prepare load-model inputs (`trainHouse*.m` plus sector scripts).
3. Load dynamic tariff/price signals (`Price.m`).
4. Open and execute the integrated Simulink model (`Final_2.slx`).

## Quick Start (MATLAB)

Prerequisites:

- MATLAB (recommended R2022a or later)
- Simulink
- Statistics and Machine Learning Toolbox (for `fitrnet` / learner export)
- Internet access (Open-Meteo and Energy-Charts API access)

Steps:

```matlab
cd('PV_Systems_PAC_SoSe_2025/src/matlab')
setupPaths
run('runHomeBEMS.m')
```

## Repository Structure

```text
PV_Systems_PAC_SoSe_2025/
  data/load-profiles/               # Input datasets (2024 + March 2025)
  docs/
    analysis/                       # Structured project analysis
    task-definition/                # PAC task/lecture PDFs
    paper/                          # Submitted paper PDF
    model-description/              # Internal model documentation
  figures/
    load-profiles/                  # Monthly + seasonal synthetic load plots
    system/                         # System-related figure assets
  models/simulink/                  # Main Simulink models (.slx)
  src/matlab/                       # MATLAB scripts for forecasting and orchestration
  LICENSE-third-party.txt
  .gitignore
  README.md
```

## Figures Included

### Seasonal Average Load

![Seasonal load profile](figures/load-profiles/Load_Profile_Seasons.png)

### Example Monthly Load (Month 1)

![Month 1 load profile](figures/load-profiles/Load_Profile_Month_1.png)

### Exchange Block Symbol

![Exchange block](figures/system/exchange-block.webp)

## Research Team and Affiliation

This research project was carried out by:

- Mohamed Shattat
- Mohamed Desouky

Affiliation: TH Köln - University of Applied Sciences, Germany.
