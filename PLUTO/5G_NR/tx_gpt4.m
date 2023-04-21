clear all;
clc;
% Set parameters
fs = 30.72e5; % Sample rate
T = 1; % Capture duration in seconds
fc = 3.5e9; % Center frequency (e.g., 3.5 GHz for 5G NR n78 band)
gain = 20; % Gain in dB
bbSymbolRate = 1e6; % 1 MSps
SamplesPerSymbol=8;
rxCenterFrequency = 2.4e9;
bbSampleRate = bbSymbolRate * SamplesPerSymbol;
% Set up the PlutoSDR

connectedRadios = findPlutoRadio; % Discover ADALM-PLUTO radio(s) connected to your computer
 radioID = connectedRadios(1).RadioID; 
rx  = sdrrx('Pluto',...
        'RadioID',             radioID,...
        'CenterFrequency',     rxCenterFrequency,...
        'BasebandSampleRate',  bbSampleRate,...
        'SamplesPerFrame',     1e6,...
        'GainSource',         'Manual',...
        'Gain',                25,...
        'OutputDataType',     'double');    

       
% Capture the signal
disp('Capturing signal...');
rxWaveform = rx();

% Release the PlutoSDR
release(rx);

% Perform 5G NR waveform analysis
disp('Analyzing signal...');

% Set 5G NR waveform parameters
bw = 100e6; % Bandwidth
nCellID = 0; % Cell ID
subcarrierSpacing = 30; % Subcarrier spacing in kHz
carrierConfig = nrCarrierConfig('NCellID', nCellID, 'SubcarrierSpacing', subcarrierSpacing);
syncConfig = nrSyncSignal('CarrierConfig', carrierConfig);

% Perform PSS and SSS correlation
[pssInd, pssCorr, sssInd, sssCorr] = nrSync(rxWaveform, syncConfig);

% Display results
fprintf('PSS Index: %d\n', pssInd);
fprintf('PSS Correlation: %f\n', pssCorr);
fprintf('SSS Index: %d\n', sssInd);
fprintf('SSS Correlation: %f\n', sssCorr);

