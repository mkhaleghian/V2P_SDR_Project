clear all;
clc;

%% Bluetooth receiver configuration
% *Initialize the Receiver Parameters*
sps = 8;   %Samples Per Symbol
symbolRate = 1000000;
Fs = sps * symbolRate;
numPackets = 20;
SamplesPerFrame= 1000000; % min 1536 sapmples is needed for Spectrum Analyser to update the display

% Create a Pluto SDR receiver object
%Gain source, specified as one of the following: 
%'AGC Slow Attack' — For signals with slowly changing power levels
%'AGC Fast Attack' — For signals with rapidly changing power levels
%'Manual' — For setting the gain manually with the Gain property

plutoRx = sdrrx( 'Pluto',...
    'RadioID','usb:0', ...
    'CenterFrequency',2.45e9, ...
    'GainSource','Manual', ...
    'Gain',      0,...
    'SamplesPerFrame', SamplesPerFrame, ...
    'OutputDataType', 'double', ...
    'BasebandSampleRate', Fs);


%% Receive waveform over the air
% Start the receiver

release(plutoRx);
disp('Starting Bluetooth Low Energy Receiver');
receivedWaveform = plutoRx();
%packet= receivedWaveform/numPackets;
%set clock 
format shortg;
rxTime1= clock;

for i=1:numPackets
    tic;
    receivedWaveform = plutoRx();
    pause(0.1);
    receiverTime(i) = toc;
    fprintf('Packet %d received.\n', i);
    tic;
end
rxTime2= clock;

diff= rxTime2-rxTime1;

le=length(receivedWaveform);
% Display the transmission time
%fprintf('Packet received time: %f seconds.\n', receiverTime);
fprintf('received Waveform length : %f \n',le);
fprintf('receive Time completed : %f \n',rxTime2);
%save to text file
writematrix(rxTime2,'rx_table.txt',"Delimiter",'tab');
type 'rx_table.txt'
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
