%% Receiving the WLAN signal
% 802.11ax configuration
clear all;
clc;
nonhtCfg = wlanNonHTConfig('Modulation', 'OFDM', ...
    'ChannelBandwidth', 'CBW20', ...
    'MCS', 0, ...
    'NumTransmitAntennas', 1, ...
    'PSDULength', 1000, ...
    'SignalChannelBandwidth', false, ...
    'BandwidthOperation', 'Absent');

% Create a WLAN Receiver object
rx = wlanReceiver('ChannelBandwidth', nonhtCfg.ChannelBandwidth, ...
    'OFDMWindowOffset', nonhtCfg.OFDMWindowOffset, ...
    'NumChannels', 1, ...
    'Channel', 6);

% Receive and demodulate the signal
for i = 1:numPackets
    % Receive the signal
    rxWaveform = plutoRx();
    
    % Demodulate the signal
    [rxBits, channelEst] = rx(rxWaveform);
    
    % Calculate the packet error rate (PER)
    per = sum(rxBits ~= in)/length(in);
    disp(['Packet ' num2str(i) ' PER: ' num2str(per)])
end

% Release resources
release(rx);
release(plutoRx);
