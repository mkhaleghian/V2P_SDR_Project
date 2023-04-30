%% Capture Transmitted Waveform
clear all;
clc;
%% Set Up Receiver Processing Parameters

% Set the downlink waveform parameters used in the app for receiver processing.
rc   = "DL-FRC-FR1-64QAM"; % Reference channel
bw   = "10MHz"; % Channel bandwidth
scs  = "30kHz"; % Subcarrier spacing
dm   = "FDD"; % Duplexing mode
rnti = 0; % Radio network temporary identifier

%% Configure SDR Receiver Object
%To capture the waveform that the app continously transmits, create an hSDRReceiver 
% object and then set the object properties.
%  -Set rx.CenterFrequency to 3.4e9, as specified in the Transmitter tab of the app.
%  -Set rx.SampleRate to a value greater than or equal to the Transmitter sample rate (Hz)
%        parameter value in the app.
%  -Set rx.Gain to any valid value that provides a successful decode of the captured waveform.
%         Valid values of gain include 'AGC Fast Attack', 'AGC Slow Attack', or an integer
%         value for the Zynq-Based, USRP Embedded, or ADALM-PLUTO radios. USRP radios only support
%         integer values. 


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


%Perform 5G receiver processing.
t3 = datetime('now');
%Initiate a capture of the 5G NR waveform transmitted by the app. 

t4 = datetime('now');
dt = between(t3,t4,'time');





rxWaveform = capture(rx,captureDuration);

% Plot the power spectral density (PSD) of the received signal:
spectrumPlotRx = spectrumAnalyzer;
spectrumPlotRx.SampleRate =  rx.SampleRate;
spectrumPlotRx.SpectrumType = "Power density";
spectrumPlotRx.YLabel = "PSD";
spectrumPlotRx.Title = "Received Signal Spectrum";
spectrumPlotRx(rxWaveform);

%% Measure EVM of Received Waveform
% Generate and extract a nrDLCarrierConfig object for a specific test model (TM)
% or fixed reference channel (FRC) using the hNRReferenceWaveformGenerator helper file.
rcwavegen = hNRReferenceWaveformGenerator(rc,bw,scs,dm);
cfgDL = rcwavegen.Config;

%Use the hNRDownlinkEVM function to analyze the waveform. The function
% performs these steps:

    %--Estimates and compensates for any frequency offset.
    %--Estimates and corrects I/Q imbalance.
    %--Synchronizes the DM-RS over one frame for frequency division duplexing (FDD)
    %   or two frames for time division duplexing (TDD).
    %--Demodulates the received waveform.
    %--Estimates the channel.
    %--Equalizes the symbols.
    %--Estimates and compensates for common phase error (CPE).
    %--Computes the physical downlink shared channel (PDSCH) EVM.
    %--Computes the physical downlink control channel (PDCCH) EVM.

% Define the configuration settings for the hNRPDSCHEVM function:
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


% save results to txt file
filename = strcat('5G_RX_', datestr(t3,'yyyymmdd_HHMMSS'), '.txt'); % Create filename with start time t3
fileID = fopen(filename, 'w'); % Open file in write mode
fprintf(fileID, 'receiving Time started at: %s\n', datestr(t3)); 
fprintf(fileID, 'receiving Time completed at: %s\n', datestr(t4));
fprintf(fileID, 'receiving Time length: %s\n', char(dt));
fclose(fileID);
