%% Capture Transmitted Waveform
clear all;
clc;


% Set up SDR receiver
rx = hSDRReceiver("Pluto");
rx.CenterFrequency = 3.4e9;
rx.SampleRate = 30.72e6;
rx.Gain = 60;

% Specify the number of contiguous 5G frames to capture
framesToCapture = 1;

% Derived parameters
captureDuration = milliseconds(10) * (framesToCapture + 1); % Increase capture frame by 1 to account for a full frame not being captured

% Initiate Waveform Capture
t3 = datetime('now');

% Perform 5G receiver processing
rxWaveform = capture(rx, captureDuration);

% Plot the power spectral density (PSD) of the received signal
spectrumPlotRx = spectrumAnalyzer;
spectrumPlotRx.SampleRate = rx.SampleRate;
spectrumPlotRx.SpectrumType = "Power density";
spectrumPlotRx.YLabel = "PSD";
spectrumPlotRx.Title = "Received Signal Spectrum";
spectrumPlotRx(rxWaveform);

% Measure EVM of Received Waveform
% Generate and extract a nrDLCarrierConfig object for a specific test model (TM)
% or fixed reference channel (FRC) using the hNRReferenceWaveformGenerator helper file.
rc = "TM"; % Update with the appropriate test model or reference channel
bw = 10e6; % Update with the appropriate bandwidth
scs = 15e3; % Update with the appropriate subcarrier spacing
dm = "downlink"; % Update with the appropriate downlink or uplink mode

% Generate reference waveform configuration
refWavegen = hNRReferenceWaveformGenerator(rc, bw, scs, dm);
cfgDL = refWavegen.Config;

% Define the configuration settings for the hNRDownlinkEVM function
cfg = struct();
cfg.PlotEVM = true;             % Plot EVM statistics
cfg.DisplayEVM = true;          % Print EVM statistics
cfg.Label = rc;                 % Set to TM name of captured waveform
cfg.SampleRate = rx.SampleRate; % Use sample rate during capture
cfg.IQImbalance = true;
cfg.TargetRNTIs = []; % Update with the appropriate RNTIs if required
cfg.CorrectCoarseFO = true;
cfg.CorrectFineFO = true;

% Compute EVM
[evmInfo, eqSym, refSym] = hNRDownlinkEVM(cfgDL, rxWaveform, cfg);

% Save results to a text file
filename = strcat('5G_RX_', datestr(t3, 'yyyymmdd_HHMMSS'), '.txt'); % Create filename with start time t3
fileID = fopen(filename, 'w'); % Open file in write mode
fprintf(fileID, 'Receiving Time started at: %s\n', datestr(t3));
fprintf(fileID, 'Receiving Time completed at: %s\n', datestr(datetime('now')));
fprintf(fileID, 'Receiving Time length: %s\n', char(datetime('now') - t3));
fclose(fileID);
