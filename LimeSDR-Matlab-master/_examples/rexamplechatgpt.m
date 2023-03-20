%% Set up LimeSDR parameters
dev = limeSDR(); % Create a LimeSDR object
dev.rx0.frequency = 2.4e9; % Set the receive frequency to 2.4 GHz
dev.rx0.samplerate = 5e6; % Set the sampling rate to 5 MHz
dev.rx0.gain = 30; % Set the receive gain to 30 dB
dev.start();
%% Receive the Bluetooth signal
samples = dev.receive(); % Receive samples from LimeSDR
plot(real(samples)); % Plot the received samples

%% Demodulate the Bluetooth signal
demodulated = demodulateBluetooth(samples, dev.rx0.samplerate); % Demodulate the Bluetooth signal
sound(demodulated, dev.rx0.samplerate); % Play the demodulated audio