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

Fs = sps * symbolRate;                 % Specify the sample rate of the waveform in Hz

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
transmitRepeat(plutoTx, waveform);

% Calculate the transmission time
transmissionTime = toc;

% Stop transmission:
pause(10);
release(plutoTx);
fprintf('Transmission stopped.\n')

% Display the transmission time
fprintf('Transmission time: %f seconds.\n', transmissionTime);
