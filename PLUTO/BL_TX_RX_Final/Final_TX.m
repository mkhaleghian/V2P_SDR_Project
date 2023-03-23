clear;
clc;

%% Generating Bluetooth Low Energy waveform
% Bluetooth Low Energy configuration
sps = 8;
symbolRate = 1000000;
numPackets= 20;
% input bit source:
in = randi([0, 1], 1000, 1);

% Generation
waveform = bleWaveformGenerator(in, 'Mode', 'LE1M', ...
    'SamplesPerSymbol', 8, ...
    'ChannelIndex', 37, ...
    'AccessAddress', [0 1 1 0 1 0 1 1 0 1 1 1 1 1 0 1 1 0 0 1 0 0 0 1 0 1 1 1 0 0 0 1]');

Fs = sps * symbolRate; 								 % Specify the sample rate of the waveform in Hz

% %% Visualize
% % Spectrum Analyzer
spectrum = spectrumAnalyzer('SampleRate', Fs);
spectrum(waveform);
release(spectrum);
% 
% % Constellation Diagram
constel = comm.ConstellationDiagram('ColorFading', true, ...
    'ShowTrajectory', 1, ...
    'ShowReferenceConstellation', false);
constel(waveform);
release(constel);
% 
% Eye Diagram
eyediagram(waveform, 2* 8);


%% Transmit waveform over the air
plutoTx = comm.SDRTxPluto(RadioID='usb:0');
plutoTx.CenterFrequency = 2.452e9;
plutoTx.Gain = -30;
plutoTx.BasebandSampleRate = Fs;
plutoTx.ShowAdvancedProperties = true;
plutoTx.FrequencyCorrection = 0;

%% Transmit each packet: Record the transmission time of each packet
packetSize = length(waveform)/numPackets;
transmissionTimes = zeros(numPackets, 1); 

% Start the timer


% Transmit waveform (for 10 sec):
format shortg;
timesending1= clock; 
for i = 1:numPackets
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
timesending2= clock; 

% Display the transmission time
fprintf('Packet Transmission time: %f seconds.\n', transmissionTime);
fprintf('Transmitting completed Time : %f \n',timesending2);

writematrix(timesending2,'tx_table.txt',"Delimiter",'tab');
type 'tx_table.txt'


%% Stop transmission:
pause(10);
release(plutoTx);
fprintf('Transmission stopped.\n')
