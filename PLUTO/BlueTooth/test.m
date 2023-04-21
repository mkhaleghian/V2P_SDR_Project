% Import the required libraries
import com.mathworks.comm.*
import com.mathworks.dsp.*
import com.mathworks.plutoradio.*

% Initialize the PlutoSDR
radio = findPlutoRadio();
%radio.reset();
radio.setCenterFrequency(2.45e9);
radio.setSampleRate(60e6);

% Generate the Bluetooth signal
cfg = bluetoothWaveformConfig;
cfg.Mode = 'BR'; % Mode of transmission as one of BR, EDR2M and EDR3M
cfg.PacketType = 'FHS';     % Packet type
cfg.SamplesPerSymbol = 60; % Samples per symbol
cfg.WhitenInitialization = [0;0;0;0;0;1;1]; % Whiten initialization

payloadLength = getPayloadLength(cfg); % Payload length in bytes
octetLength = 8;
dataBits = randi([0 1],payloadLength*octetLength,1); % Generate random payload bits
txWaveform = bluetoothWaveformGenerator(dataBits,cfg); % Create Bluetooth waveform

% Transmit the Bluetooth signal
radio.writeIQ(txWaveform);

% Close the PlutoSDR
radio.close();