clear;
clc;

%% Bluetooth receiver configuration
% *Initialize the Receiver Parameters*
sps = 8;
symbolRate = 1000000;
Fs = sps * symbolRate;
numPackets = 10;
SamplesPerFrame= 2000; % min 1536 sapmples is needed for Spectrum Analyser to update the display

% Create a Pluto SDR receiver object
%Gain source, specified as one of the following: 
%'AGC Slow Attack' — For signals with slowly changing power levels
%'AGC Fast Attack' — For signals with rapidly changing power levels
%'Manual' — For setting the gain manually with the Gain property

plutoRx = sdrrx( 'Pluto',...
    'RadioID','usb:0', ...
    'CenterFrequency',2.45e9, ...
    'GainSource','AGC Fast Attack', ...
    'SamplesPerFrame', SamplesPerFrame, ...
    'OutputDataType', 'double', ...
    'BasebandSampleRate', Fs);


%% Receive waveform over the air
% Start the receiver

release(plutoRx);
disp('Starting Bluetooth Low Energy Receiver');
receivedWaveform = plutoRx();
packet= receivedWaveform/numPackets;

for i=1:numPackets
    tic;
    receivedWaveform = plutoRx();
    pause(0.1);
    receiverTime(i) = toc;
    fprintf('Packet %d received.\n', i);
    tic;
end

le=length(receivedWaveform);
% Display the transmission time
fprintf('Packet received time: %f seconds.\n', receiverTime);
fprintf('received Waveform length : %f \n',le);
%% Visualize

% Setup spectrum viewer
spectrumScope = dsp.SpectrumAnalyzer( ...
    'SampleRate',       Fs,...
    'SpectrumType',     'Power density', ...
    'SpectralAverages', 10, ...
    'YLimits',          [-130 -20], ...
    'Title',            'Received Baseband Bluetooth LE Signal Spectrum', ...
    'YLabel',           'Power spectral density');



% Show power spectral density of the received waveform
spectrumScope(receivedWaveform);

%% *Receiver Processing*


%% packet lost


%% Stop the receiver
pause(5);
release(plutoRx);
disp('Receiver stopped.');
