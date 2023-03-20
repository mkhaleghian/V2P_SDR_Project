%% Bluetooth LE Waveform Generation and Visualizatio
% transmit arbitrary signal using LimeSDR-USB



%% 
clc
clear all

addpath('../_library') % add path with LimeSuite library 

%% Initialize parameters
sps = 8;          % Samples per symbol
TotalTime   = 20;       % Time of observation, s
Fc          = 2.401e9;   % Carrier Frequency, Hz
Fs          = 4e6;      % Frequency of sampling frequency, Hz
Ts          = 4e0;      % Signal duration, s
Fsig        = 0.5e0;    % Frequency of desired signal, Hz
Fdev        = 1e5;      % Frequency of deviation, Hz
Fif         = 2e5;      % Intermediate frequency, Hz
Asig        = 1;        % Amplitude of signal, [-1,1]
BW          = 2e6;      % Bandwidth of the signal, Hz (5-40MHz and 50-130Mhz)
RxGain      = 30;       % Receiver Gain, dB


%% (1) Open a device handle:
dev = limeSDR(); % Open device

%% % (3) Read parameters from the devices
ChipTemp       = dev.chiptemp;

%% (2) Setup device parameters. These may be changed while the device is actively streaming.
dev.rx0.frequency   = Fc;
dev.rx0.samplerate  = Fs;
dev.rx0.bandwidth   = BW;
dev.rx0.gain        = RxGain;
dev.rx0.antenna     = 1;     % LNA_L

%% (3) Read parameters from the device

Fs_dev_rx      = dev.rx0.samplerate;  % in SPS
Fc_dev_rx      = dev.rx0.frequency;  
BW_dev_rx      = dev.rx0.bandwidth;
Ant_dev_rx     = dev.rx0.antenna;
RxGain_dev    = dev.rx0.gain;

fprintf('Device temperature: %3.1fC\n', ChipTemp);
fprintf('Rx Device sampling frequency: %3.1fHz, Initial sampling frequency: %3.1fHz\n', Fs_dev_rx, Fs);
fprintf('Rx Device carrier frequency: %3.1fHz, Initial carrier frequency: %3.1fHz\n', Fc_dev_rx, Fc);
fprintf('Rx Device bandwidth: %3.1fHz, Initial bandwith: %3.1fHz\n', BW_dev_rx, BW);
fprintf('Rx Device antenna: %d \n', Ant_dev_rx);
fprintf('Rx Device gain: %3.1fdB, Initial gain: %3.1fdB\n', RxGain_dev, RxGain);


%%  % (4) Create empty array for the received signal
bufferRx    = complex(zeros(TotalTime*Fs,1));


 %% (5) Enable stream parameters. These may NOT be changed while the device is streaming.
dev.rx0.enable;

%% (6) Calibrate RX channel
dev.rx0.calibrate;

%% (7) Start the module
dev.start();
fprintf('Start LimeSDR\n');

%% (8) Receive samples on RX0 channel




indRx = 1;  % index of the last received sample
for idxLoop = 1:round(TotalTime/Ts)
    tic;
    [samples, ~, samplesLength]             = dev.receive(Fs*Ts,0);
    bufferRx(indRx:indRx+samplesLength-1)   = samples;
    indRx           = indRx + samplesLength;
    status          = dev.rx0.status;
    fprintf('Received samples: %d\n', samplesLength);
    fprintf('Fifo size: %d\n', status.fifoFilledCount);
end
pause(1)

%% Visualize

% %Spectrum Analyzer
% %Create a dsp.SpectrumAnalyzer object
% sa = dsp.SpectrumAnalyzer('SampleRate', Fs_dev_rx, 'SpectralAverages', 10);
% 
% %Display the spectrum of the received signal
% figure;
% step(sa, bufferRx);
%  
% 

%% Visualize

 spectrumScope = dsp.SpectrumAnalyzer( ...
    'SampleRate',       Fs_dev_rx*sps,...
    'SpectrumType',     'Power density', ...
    'SpectralAverages', 10, ...
    'YLimits',          [-100 0], ...
    'Title',            'Baseband Bluetooth LE Signal Spectrum', ...
    'YLabel',           'Power spectral density');

% Show power spectral density of the Bluetooth LE signal
figure(1);
spectrumScope(bufferRx);
% Show power spectral density of the Bluetooth LE signal
step(spectrumScope, bufferRx);

%% % (10) Plot spectrogram (Signal Processing Toolbox is required)
tic
figure(2)
spectrogram(bufferRx,2^12,2^10,2^12,'centered','yaxis')
fprintf('Time for visualisation: %g\n', toc);

%% (9) Cleanup and shutdown by stopping the RX stream and having MATLAB delete the handle object.
dev.stop();
clear dev;

fprintf('Stop LimeSDR\n');


