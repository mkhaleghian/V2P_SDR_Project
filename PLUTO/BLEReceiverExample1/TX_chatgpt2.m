%% Generating Bluetooth Low Energy waveform
% Bluetooth Low Energy configuration
sps = 8;
symbolRate = 1000000;
% input bit source:
in = randi([0, 1], 1000, 1);

% Generation
waveform = bleWaveformGenerator(in, 'Mode', 'LE1M', ...
    'SamplesPerSymbol', 8, ...
    'ChannelIndex', 37, ...
    'AccessAddress', [0 1 1 0 1 0 1 1 0 1 1 1 1 1 0 1 1 0 0 1 0 0 0 1 0 1 1 1 0 0 0 1]');

packetLength = length(waveform);        % Length of each packet
totalPackets = 10;                      % Total number of packets to transmit

Fs = sps * symbolRate;                  % Specify the sample rate of the waveform in Hz

%% Transmit waveform over the air
plutoTx = sdrtx('Pluto');
plutoTx.CenterFrequency = 2.402e9;
plutoTx.Gain = -10;
plutoTx.BasebandSampleRate = Fs;
plutoTx.ShowAdvancedProperties = true;
plutoTx.FrequencyCorrection = 0;

% Start the timer
tic;

% Transmit waveform (for 10 sec):
for i = 1:totalPackets
    transmitRepeat(plutoTx, waveform);
    pause(0.1); % Wait for packet to be transmitted before transmitting the next one
    
    % Calculate the transmission time for the current packet
    transmissionTime = toc;
    
    % Display the transmission time for the current packet
    fprintf('Packet %d transmission time: %f seconds.\n', i, transmissionTime);
    
    % Start the timer again for the next packet
    tic;
end

% Stop transmission:
pause(10);
release(plutoTx);
fprintf('Transmission stopped.\n')
