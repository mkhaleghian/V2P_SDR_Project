sps = 8;
symbolRate = 1000000;
Fs = sps * symbolRate; %sampling rate in samples per second (Baseband Sample Rate)
numPackets = 10;
SamplePerFrame = 10;    %Expected SamplesPerFrame to be a scalar with value <= 1.67772e+07.
% Set the packet duration in seconds
packetDuration = 0.005; % 5 ms

% Calculate the packet size
packetSize = sps * symbolRate * packetDuration;

% Create a Pluto SDR receiver object
plutoRx = sdrrx( 'Pluto',...
    'RadioID','usb:0', ...
    'CenterFrequency',2.45e9, ...
    'GainSource','AGC Fast Attack', ...
    'SamplesPerFrame', SamplePerFrame, ...  
    'OutputDataType', 'double', ...
    'BasebandSampleRate', Fs);

data = plutoRx();

length(data)






% Release the Pluto SDR receiver object
release(plutoRx);