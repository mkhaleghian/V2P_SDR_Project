%% Bluetooth receiver configuration
% Initialize the Receiver Parameters

% Assuming each Bluetooth packet contains the same number of sample
% packetSize = sps * symbolRate * packetDuration;
% receiverTime = (packetIndex - 1) * packetSize / Fs;   packet receiver time


sps = 8;
symbolRate = 1000000;
Fs = sps * symbolRate; %sampling rate in samples per second (Baseband Sample Rate)
numPackets = 10;
SamplePerFrame = 1000000;    %Expected SamplesPerFrame to be a scalar with value <= 1.67772e+07.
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

% Receive Bluetooth packets and calculate packet receiver time
for i = 1:numPackets
    % Receive one packet
    [data, ~, lostSamples] = plutoRx();
    packetsizee=data/numPackets
    % Calculate the packet receiver time
    receiverTime = (i-1) * packetSize / Fs;
    
    % Print the packet receiver time to the console
    disp(['Packet ', num2str(i), ' received at ', num2str(receiverTime), ' seconds.'])
end





% Release the Pluto SDR receiver object
release(plutoRx);
