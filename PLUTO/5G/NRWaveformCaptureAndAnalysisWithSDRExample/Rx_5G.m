%% Capture Transmitted Waveform

%% Set Up Receiver Processing Parameters
% Set the downlink waveform parameters used in the app for receiver processing.
rc   = "DL-FRC-FR1-64QAM"; % Reference channel
bw   = "10MHz"; % Channel bandwidth
scs  = "30kHz"; % Subcarrier spacing
dm   = "FDD"; % Duplexing mode
rnti = 0; % Radio network temporary identifier

%% Configure SDR Receiver Object
rx    = hSDRReceiver("Pluto"); % SDR receiver object
rx.CenterFrequency = 3.4e9; 
rx.SampleRate      = 30.72e6;
rx.Gain            =  60; 

% Specify the number of contiguous 5G frames to capture. One frame equates to 10 milliseconds.

framesToCapture    = 1;

% Derived parameters
captureDuration = milliseconds(10)*(framesToCapture+1); % Increase capture frame by 1 
% to account for a full frame not being captured

%% Initiate Waveform Capture

%Initiate a capture of the 5G NR waveform transmitted by the app. 
rxWaveform = capture(rx,captureDuration);
% Plot the power spectral density (PSD) of the received signal.
spectrumPlotRx = spectrumAnalyzer;
spectrumPlotRx.SampleRate =  rx.SampleRate;
spectrumPlotRx.SpectrumType = "Power density";
spectrumPlotRx.YLabel = "PSD";
spectrumPlotRx.Title = "Received Signal Spectrum";
spectrumPlotRx(rxWaveform);

%% Measure EVM of Received Waveform

rcwavegen = hNRReferenceWaveformGenerator(rc,bw,scs,dm);
cfgDL = rcwavegen.Config;

cfg = struct();
cfg.PlotEVM = true;             % Plot EVM statistics 
cfg.DisplayEVM = true;          % Print EVM statistics
cfg.Label = rc;                 % Set to TM name of captured waveform
cfg.SampleRate = rx.SampleRate; % Use sample rate during capture
cfg.IQImbalance = true;
cfg.TargetRNTIs = rnti;
cfg.CorrectCoarseFO = true;
cfg.CorrectFineFO = true;

[evmInfo,eqSym,refSym] = hNRDownlinkEVM(cfgDL,rxWaveform,cfg);



