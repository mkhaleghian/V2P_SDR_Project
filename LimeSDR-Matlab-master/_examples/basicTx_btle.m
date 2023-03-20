%
%  transmit arbitrary signal using LimeSDR-USB
%
% 
%    


clc
clear all

addpath('../_library') % add path with LimeSuite library 

%% Initialize parameters
TotalTime   = 20;       % Time of observation, s
Fc          = 2.4e9;    % Carrier Frequency, Hz
Fs          = 4e6;      % Frequency of sampling frequency, Hz
Ts          = 4e0;      % Signal duration, s
Fsig        = 0.5e0;    % Frequency of desired signal, Hz
Fdev        = 1e5;      % Frequency of deviation, Hz
Fif         = 2e5;      % Intermediate frequency, Hz
Asig        = 1;        % Amplitude of signal, V
BW          = 2e6;      % Bandwidth of the signal, Hz (5-40MHz and 50-130Mhz)
Gain        = 30;       % Receiver Gain, dB

%% (1) Open a device handle:
dev = limeSDR(); % Open device
dev.version;
%% (2) Setup device parameters. These may be changed while the device is actively streaming.
dev.tx0.frequency   = Fc;    % when set to 2450e6, samples are real, not complex.
dev.tx0.samplerate  = Fs;    % when set to 40e6, 50e6, overflow may occur.The sample rate would be twice the bandwidth of the signal
dev.tx0.bandwidth   = BW;
dev.tx0.gain        = Gain;
dev.tx0.antenna     = 1;     % TX_PATH1

%% (3) Read parameters from the device
Fs_dev      = dev.tx0.samplerate;  % in SPS
Fc_dev      = dev.tx0.frequency;
BW_dev      = dev.tx0.bandwidth;
Ant_dev     = dev.tx0.antenna;
Gain_dev    = dev.tx0.gain;
ChipTemp    = dev.chiptemp;
fprintf('Device sampling frequency: %3.1fHz, Initial sampling frequency: %3.1fHz\n', Fs_dev, Fs);
fprintf('Device carrier frequency: %3.1fHz, Initial carrier frequency: %3.1fHz\n', Fc_dev, Fc);
fprintf('Device bandwidth: %3.1fHz, Initial bandwith: %3.1fHz\n', BW_dev, BW);
fprintf('Device antenna: %d \n', Ant_dev);
fprintf('Device gain: %3.1fdB, Initial gain: %3.1fdB\n', Gain_dev, Gain);
fprintf('Device temperature: %3.1fC\n', ChipTemp);

%% (4) Generate  signal

% Bluetooth Low Energy configuration
sps = 8;
symbolRate = 2000000;
% input bit source:
in = randi([0, 1], 1000, 1);

% Generation
waveform = bleWaveformGenerator(in, 'Mode', 'LE2M', ...
    'SamplesPerSymbol', 8, ...
    'ChannelIndex', 37, ...
    'AccessAddress', [0 1 1 0 1 0 1 1 0 1 1 1 1 1 0 1 1 0 0 1 0 0 0 1 0 1 1 1 0 0 0 1]');

Fs = sps * symbolRate; 		 % Specify the sample rate of the waveform in Hz


%% (5) Enable stream parameters. These may NOT be changed while the device is streaming.
dev.tx0.enable;

%% (6) Calibrate TX channel
dev.tx0.calibrate;

%% (7) Start the module
dev.start();
fprintf('Start LimeSDR\n');

%% (8) Receive samples on RX0 channel
for idxLoop = 1:round(TotalTime/Ts)
    tic;
    dev.transmit(waveform);
    fprintf('Loading Time: %g\n', toc);
    status = dev.tx0.status;
    fprintf('Fifo size: %d\n', status.fifoFilledCount);
    pause(Ts-2*toc)
end
pause(1)

%% (9) Visualize

% Spectrum Analyzer
spectrum = spectrumAnalyzer('SampleRate', Fs);
spectrum(waveform);
release(spectrum);

% Constellation Diagram
constel = comm.ConstellationDiagram('ColorFading', true, ...
    'ShowTrajectory', 1, ...
    'ShowReferenceConstellation', false);
constel(waveform);
release(constel);

% Eye Diagram
eyediagram(waveform, 2* 8);


%% (10) Cleanup and shutdown by stopping the RX stream and having MATLAB delete the handle object.
dev.stop();
clear dev;

fprintf('Stop LimeSDR\n');


%% Run Time

% % RunTime = 0;
% DurTime = 10;
% RecordPoint=1e6;
% FrameTime= RecordPoint/dv.rx0.samplerate;
% data=[];
% while RunTime <= DurTime
%     data=[data dev.receive(RecordPoint)];
%     RunTime = RunTime + FrameTime;
% end
% plot(abs(fft(data,1e6)));
% 
% 


