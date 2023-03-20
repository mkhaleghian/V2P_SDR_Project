%% Bluetooth LE Waveform Generation and Visualizatio
% transmit arbitrary signal using LimeSDR-USB



%% 
clc
clear all

addpath('../_library') % add path with LimeSuite library 

%% Initialize parameters
TotalTime   = 20;       % Time of observation, s
Fc          = 2.401e9;    % Carrier Frequency, Hz
Fs          = 4e6;      % Frequency of sampling frequency, Hz
Ts          = 4e0;      % Signal duration, s
Fsig        = 0.5e0;    % Frequency of desired signal, Hz
Fdev        = 1e5;      % Frequency of deviation, Hz
Fif         = 2e5;      % Intermediate frequency, Hz
Asig        = 1;        % Amplitude of signal, V
BW          = 2e6;      % Bandwidth of the signal, Hz (5-40MHz and 50-130Mhz)
Gain        = 35;       % Receiver Gain, dB

%% (1) Open a device handle:
dev = limeSDR(); % Open device
dev.version
%% (2) Setup device parameters. These may be changed while the device is actively streaming.
dev.tx0.frequency   = Fc;    % when set to 2450e6, samples are real, not complex.
dev.tx0.samplerate  = Fs;    % when set to 40e6, 50e6, overflow may occur.The sample rate would be twice the bandwidth of the signal
dev.tx0.bandwidth   = BW;
dev.tx0.gain        = Gain;
dev.tx0.antenna     = 2;     % TX_PATH1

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

%% (4) Initialize Parameters for Waveform Generation

% Specify the input parameters for generating Bluetooth LE waveform
numPackets = 10;    % Number of packets to generate
sps = 16;           % Samples per symbol
messageLen = 2000;  % Length of message in bits
phyMode = 'LE1M';   % Select one mode from the set {'LE1M','LE2M','LE500K','LE125K'};
channelBW = 2e6;    % Channel spacing (Hz) as per standard
% Define symbol rate based on the PHY mode
if any(strcmp(phyMode,{'LE1M','LE500K','LE125K'}))
    symbolRate = 1e6;
else
    symbolRate = 2e6;
end


%% (5) Create Objects for Visualization
% Create a spectrum analyzer object
specAn = dsp.SpectrumAnalyzer('SpectrumType','Power density');
specAn.SampleRate = symbolRate*sps;

% Create a time scope object
timeScope = timescope('SampleRate', symbolRate*sps,'TimeSpanSource','Auto',...
     'ShowLegend',true);

%% (6) Waveform Generation and Visualization
% Loop over the number of packets, generating a Bluetooth LE waveform and
% plotting the waveform spectrum
rng default;
for packetIdx = 1:numPackets
    message = randi([0 1],messageLen,1);   % Message bits generation
    channelIndex = randi([0 39],1,1);     % Channel index decimal value

    if(channelIndex >=37)
        % Default access address for periodic advertising channels
        accessAddress = [0 1 1 0 1 0 1 1 0 1 1 1 1 1 0 1 1 0 0 ...
                            1 0 0 0 1 0 1 1 1 0 0 0 1]';
    else
        % Random access address for data channels
        % Ideally, this access address value should meet the requirements
        % specified in Section 2.1.2 of volume 6 of the Bluetooth Core
        % Specification.
        accessAddress = [0 0 0 0 0 0 0 1 0 0 1 0 0 ...
            0 1 1 0 1 0 0 0 1 0 1 0 1 1 0 0 1 1 1]';
    end

    waveform = bleWaveformGenerator(message,...
                                    'Mode',phyMode,...
                                    'SamplesPerSymbol',sps,...
                                    'ChannelIndex',channelIndex,...
                                    'AccessAddress',accessAddress);

    specAn.FrequencyOffset = channelBW*channelIndex;
    specAn.Title = ['Spectrum of ',phyMode,' Waveform for Channel Index = ', num2str(channelIndex)];

    tic
    while toc < 0.5 % To hold the spectrum for 0.5 seconds
        specAn(waveform);
    end

    % Plot the generated waveform
    timeScope.Title = ['Bluetooth LE ',phyMode,' Waveform for Channel Index = ', num2str(channelIndex)];
    timeScope(waveform);
end

 %% (7) Enable stream parameters. These may NOT be changed while the device is streaming.
dev.tx0.enable;

%% (8) Calibrate TX channel
dev.tx0.calibrate;

%% (9) Start the module
dev.start();
fprintf('Start LimeSDR\n');

%% (10) Receive samples on RX0 channel

%This code snippet is likely a part of a MATLAB script or function, 
% where a waveform is being transmitted using some kind of hardware device,
% and then the status of the device's TX0 channel is being checked.

%The code is using a for loop to transmit the waveform multiple times,
% with the number of iterations determined by
% the value of "round(TotalTime/Ts)". The "TotalTime" variable likely
% represents the total time duration for which the waveform needs to
% be transmitted, while "Ts" represents the time interval between
% consecutive transmissions.

%Within the loop, the waveform is transmitted using
% the "dev.transmit(waveform)" function, which is likely a custom
% function defined for the particular hardware device being used.
% The "tic" and "toc" commands are used to measure the time taken
% to transmit the waveform and display it using the "fprintf" command.

%The status of the device's TX0 channel is then checked 
% using "status = dev.tx0.status", which is likely a custom
% function to query the device's status registers or other
% communication interfaces. The FIFO size of the TX0 channel
% is then displayed 
% using "fprintf('Fifo size: %d\n', status.fifoFilledCount)".

%Finally, the loop pauses for a duration of "Ts-2*toc",
% which is likely done to ensure that the time interval between
% consecutive transmissions is as close to "Ts" as possible,
% even accounting for the time taken to transmit the waveform.
% The "pause(1)" command at the end of the loop is likely used to
% ensure that any final transmission is completed
% before the script or function terminates.


for idxLoop = 1:round(TotalTime/Ts)
    tic;
    dev.transmit(waveform);
    fprintf('Loading Time: %g\n', toc);
    status = dev.tx0.status;
    fprintf('Fifo size: %d\n', status.fifoFilledCount);
    pause(Ts-2*toc)
end
pause(5)


%% (11) Cleanup and shutdown by stopping the RX stream and having MATLAB delete the handle object.
dev.stop();
clear dev;

fprintf('Stop LimeSDR\n');


