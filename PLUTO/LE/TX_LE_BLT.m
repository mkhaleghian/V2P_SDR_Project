%% Bluetooth LE Waveform Generation and Transmission Using SDR

% PHY transmission modes : 
% (i) LE1M - Uncoded PHY with data rate of 1 Mbps 
% (ii) LE2M - Uncoded PHY with data rate of 2 Mbps 
% (iii) LE500K - Coded PHY with data rate of 500 Kbps 
% (iv) LE125K - Coded PHY with data rate of 125 Kbps

%Access Address: Specifies the connection address shared 
% between two Bluetooth LE devices using a 32-bit sequence.
%
%Coding Indicator: 2-bit sequence used for differentiating coded 
% modes (LE125K and LE500K).
%
%Payload: Input message bits including both protocol data unit (PDU)
% and cyclic redundancy check (CRC). The maximum message
% size is 2080 bits.
%
%Termination Fields: Two 3-bit vectors of zeros, used in forward
% error correction encoding. The termination fields are present
% for coded modes (LE500K and LE125K) only.
%
%The general structure of the Bluetooth LE transmitter example is described as follows:
%   1-Generate link layer PDUs
%   2-Generate baseband IQ waveforms
%   3-Transmitter processing
%
%   
%
%
%% Configuration
clear all;
clc;
% Configure an advertising channel PDU
cfgLLAdv = bleLLAdvertisingChannelPDUConfig;
cfgLLAdv.PDUType         = 'Advertising indication';
cfgLLAdv.AdvertisingData = '0123456789ABCDEF';
cfgLLAdv.AdvertiserAddress = '1234567890AB';

% Generate an advertising channel PDU
messageBits = bleLLAdvertisingChannelPDU(cfgLLAdv);

%% Generate Baseband IQ Waveforms

phyMode = 'LE1M'; % Select one mode from the set {'LE1M','LE2M','LE500K','LE125K'}
sps = 8;          % Samples per symbol
channelIndex = 37;  % Channel index value in the range [0,39]
accessAddressLen = 32;% Length of access address
accessAddressHex = '8E89BED6';  % Access address value in hexadecimal
accessAddressBin = int2bit(hex2dec(accessAddressHex),accessAddressLen,false); % Access address in binary

% Symbol rate based on |'Mode'|
symbolRate = 1e6;
if strcmp(phyMode,'LE1M')
    symbolRate = 2e6;
end

% Generate Bluetooth LE waveform
txWaveform = bleWaveformGenerator(messageBits,...
    'Mode',            phyMode,...
    'SamplesPerSymbol',sps,...
    'ChannelIndex',    channelIndex,...
    'AccessAddress',   accessAddressBin);

% Set up spectrum viewer
spectrumScope = spectrumAnalyzer('Method','welch', ...
    'SampleRate',       symbolRate*sps,...
    'SpectrumType',     'Power density', ...
    'SpectralAverages', 10, ...
    'YLimits',          [-130 0], ...
    'Title',            'Baseband Bluetooth LE Signal Spectrum', ...
    'YLabel',           'Power spectral density');

% Show power spectral density of the Bluetooth LE signal
spectrumScope(txWaveform);


%% Transmitter Processing

% Initialize the parameters required for signal source
txCenterFrequency       = 2.45e9;  % Varies based on channel index value
txFrameLength           = length(txWaveform);
txNumberOfFrames        = 1e4;
txFrontEndSampleRate    = symbolRate*sps;

% The default signal source is 'File'
signalSink = 'ADALM-PLUTO';

if strcmp(signalSink,'File')

    sigSink = comm.BasebandFileWriter('CenterFrequency',txCenterFrequency,...
        'Filename','bleCaptures.bb',...
        'SampleRate',txFrontEndSampleRate);
    sigSink(txWaveform); % Writing to a baseband file 'bleCaptures.bb'

elseif strcmp(signalSink,'ADALM-PLUTO')

    % First check if the HSP exists
    if isempty(which('plutoradio.internal.getRootDir'))
        error(message('comm_demos:common:NoSupportPackage', ...
                      'Communications Toolbox Support Package for ADALM-PLUTO Radio',...
                      ['<a href="https://www.mathworks.com/hardware-support/' ...
                      'adalm-pluto-radio.html">ADALM-PLUTO Radio Support From Communications Toolbox</a>']));
    end
    connectedRadios = findPlutoRadio; % Discover ADALM-PLUTO radio(s) connected to your computer

 %set clock 
t1 = datetime('now');

    radioID = connectedRadios(1).RadioID;
    sigSink = sdrtx( 'Pluto',...
        'RadioID',           radioID,...
        'CenterFrequency',   txCenterFrequency,...
        'Gain',              0,...
        'SamplesPerFrame',   txFrameLength,...
        'BasebandSampleRate',txFrontEndSampleRate);
    % The transfer of baseband data to the SDR hardware is enclosed in a
    % try/catch block. This means that if an error occurs during the
    % transmission, the hardware resources used by the SDR System
    % object(TM) are released.
    currentFrame = 1;
    try
        while currentFrame <= txNumberOfFrames
            % Data transmission
            sigSink(txWaveform);
            % Update the counter
            currentFrame = currentFrame + 1;
        end
    catch ME
        release(sigSink);
        rethrow(ME)
    end
else
    error('Invalid signal sink. Valid entries are File and ADALM-PLUTO.');
end

%End transmit package Time: 
t2 = datetime('now');
dt = between(t1,t2,'time');

% Release the signal sink
release(sigSink)

fprintf('Transmit Time started at : %s\n',t1);
fprintf('Transmit Time completed at : %s\n',t2);
fprintf('Transmission Time length : %s\n',dt);


% Save results to txt file
filename = strcat('LE_TX_', datestr(t1,'yyyymmdd_HHMMSS'), '.txt'); % Create filename with start time t1
fileID = fopen(filename, 'w'); % Open file in write mode
fprintf(fileID, 'Transmit Time started at: %s\n', datestr(t1)); 
fprintf(fileID, 'Transmit Time completed at: %s\n', datestr(t2)); 
fprintf(fileID,'Transmission Time length: %s\n', char(dt));
fclose(fileID);
