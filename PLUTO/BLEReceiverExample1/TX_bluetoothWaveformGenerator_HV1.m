
%% Generate Multipacket Bluetooth BR/EDR Waveform with HV1 Packets
clc
%Specify the number of HV1 packets. 
numPackets = 10;
sps = 8;     % Samples per symbol
% Create a default  Bluetooth Basic Rate/Enhanced Data Rate
% BR/EDR waveform configuration object.
% Specify the packet type as HV1.  HV1 is a packet type
% in Bluetooth BR/EDR that carries 1 voice sample per packet.

cfgWaveform = bluetoothWaveformConfig;
cfgWaveform.PacketType = 'HV1';

% Create a random input bit vector containing concatenated payloads.
numBits = getPayloadLength(cfgWaveform)*sps*numPackets; % Byte to bit conversion
dataBits = randi([0 1],numBits,1);
fprintf('Byte to bit conversion:')
disp(numBits)

%Set the symbol rate.
symbolRate = 1e6; % In MHz

% Generate the Bluetooth BR/EDR waveform.
waveform = bluetoothWaveformGenerator(dataBits,cfgWaveform);


%% Visualize
%Create a spectrum analyzer System object to display the frequency spectrum
% of the generated Bluetooth BR/EDR waveform. 
% Set the sample rate of the frequency spectrum.
%
scope = spectrumAnalyzer;
scope.SampleRate = cfgWaveform.SamplesPerSymbol*symbolRate;
%Plot the Bluetooth BR/EDR waveform.
scope(waveform);


% Constellation Diagram
constel = comm.ConstellationDiagram('ColorFading', true, ...
    'ShowTrajectory', 1, ...
    'ShowReferenceConstellation', false);
constel(waveform);
release(constel);
% 
% Eye Diagram
eyediagram(waveform, 2* 8);


%% Transmit waveform over the air
plutoTx = sdrtx('Pluto');
plutoTx.CenterFrequency = 2.402e9;
plutoTx.Gain = -10;
plutoTx.BasebandSampleRate = Fs;
plutoTx.ShowAdvancedProperties = true;
plutoTx.FrequencyCorrection = 0;
plutoTx.info


%% Transmit each packet: Record the transmission time of each packet
packetSize = length(waveform)/numPackets;
transmissionTimes = zeros(numPackets, 1); 

% Start the timer


% Transmit waveform (for 10 sec):
for i = 1:totalPackets
    tic;
    transmitRepeat(plutoTx, waveform);

    % Wait for packet to be transmitted before transmitting the next one
        % Adding a pause(0.1) command inside the loop allows time for each
        % packet to be fully transmitted before the next packet is 
        % transmitted. The duration of the pause may need to be 
        % adjusted depending on the transmission rate and the packet size.

  
    pause(0.1);
    
    % Calculate the transmission time for the current packet
    transmissionTime(i) = toc;
    
    % Display the transmission time for the current packet
    %fprintf('Packet %d transmission time: %f seconds.\n', i, transmissionTime);
    
    % Start the timer again for the next packet
    tic;
end

% Display the transmission time
fprintf('Packet Transmission time: %f seconds.\n', transmissionTime);
%% Stop transmission:
pause(10);
release(plutoTx);
fprintf('Transmission stopped.\n')

