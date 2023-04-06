%Image Transmission Using 802.11 Waveform and SDR

close all
clear all
clc


% SDR Setup
channel = "OverTheAir";
if strcmpi(channel,"OverTheAir")
    deviceName = "Pluto";
    channelNumber = 5;
    frequencyBand = 2.4;
    txGain = -10;
elseif strcmpi(channel,"GaussianNoise")
    % Specify SNR of received signal for a simulated channel 
    SNR = 20;
end

%Configure all the scopes and figures for the example.
% Setup handle for image plot
if ~exist('imFig','var') || ~ishandle(imFig) %#ok<SUSENS> 
    imFig = figure;
    imFig.NumberTitle = 'off';
    imFig.Name = 'Image Plot';
    imFig.Visible = 'off';
else
    clf(imFig); % Clear figure
    imFig.Visible = 'off';
end

% Setup Spectrum viewer
spectrumScope = spectrumAnalyzer( SpectrumType='power-density', Title='Received Baseband WLAN Signal Spectrum', YLabel='Power spectral density', Position=[69 376 800 450]);

% Setup the constellation diagram viewer for equalized WLAN symbols
refQAM = wlanReferenceSymbols('64QAM');
constellation = comm.ConstellationDiagram(Title='Equalized WLAN Symbols', ShowReferenceConstellation=true, ReferenceConstellation=refQAM, Position=[878 376 460 460]);


%%%%%%%%%%Transmitter Design%%%%%%%%%%%%%%%%%%%

% Input an image file and convert to binary stream
fileTx = 'UTC.png';                              % Image file name
fData = imread(fileTx);                          % Read image data from file
scale = 1;                                       % Image scaling factor (original scale = 0.2)
origSize = size(fData);                          % Original input image size
scaledSize = max(floor(scale.*origSize(1:2)),1); % Calculate new image size
heightIx = min(round(((1:scaledSize(1))-0.5)./scale+0.5),origSize(1));
widthIx = min(round(((1:scaledSize(2))-0.5)./scale+0.5),origSize(2));
fData = fData(heightIx,widthIx,:);               % Resize image
imsize = size(fData);                            % Store new image size
txImage = fData(:);

% Plot transmit image
imFig.Visible = 'on';
subplot(211);
imshow(fData);
title('Transmitted Image');
subplot(212);
title('Received image appears here...');
set(gca,'Visible','off');
set(findall(gca, 'type', 'text'), 'visible', 'on');


%Fragment Transmit Data
%Split the data stream (txImage) into smaller transmit units (MSDUs) of size msduLength. 
%Then, create an MPDU for each transmit unit using the wlanMACFrame function. Each call to this function creates an MPDU corresponding to the given MSDU and the frame configuration object. 
%Next, create the frame configuration object using wlanMACFrameConfig to configure the sequence number of the MPDU. All the MPDUs are then sequentially passed to the physical layer for transmission.
%To ensure that the MSDU size of the transmission does not exceed the standard-specified maximum, set the msduLength field to 2304 bytes. To make all MPDUs the same size, append zeros to the data in the last MPDU. 

msduLength = 2304; % MSDU length in bytes
numMSDUs = ceil(length(txImage)/msduLength);
padZeros = msduLength-mod(length(txImage),msduLength);
txData = [txImage;zeros(padZeros,1)];
txDataBits = double(reshape(de2bi(txData, 8)',[],1));

% Divide input data stream into fragments
bitsPerOctet = 8;
data = zeros(0,1);

for i=0:numMSDUs-1

    % Extract image data (in octets) for each MPDU
    frameBody = txData(i*msduLength+1:msduLength*(i+1),:);

    % Create MAC frame configuration object and configure sequence number
    cfgMAC = wlanMACFrameConfig(FrameType='Data',SequenceNumber=i);

    % Generate MPDU
    [psdu, lengthMPDU]= wlanMACFrame(frameBody,cfgMAC,OutputFormat='bits');

    % Concatenate PSDUs for waveform generation
    data = [data; psdu]; %#ok<AGROW>

end


%Generate 802.11a Baseband WLAN Signal
%Synthesize a non-HT waveform using the wlanWaveformGenerator function with a non-HT format configuration object created by the wlanNonHTConfig object. 
%In this example, the configuration object has a 20 MHz bandwidth, one transmit antenna and 64QAM rate 2/3 (MCS 6).

nonHTcfg = wlanNonHTConfig;       % Create packet configuration
nonHTcfg.MCS = 6;                 % Modulation: 64QAM Rate: 2/3
nonHTcfg.NumTransmitAntennas = 1; % Number of transmit antenna
chanBW = nonHTcfg.ChannelBandwidth;
nonHTcfg.PSDULength = lengthMPDU; % Set the PSDU length


%Initialize the scrambler with a random integer for each packet.
scramblerInitialization = randi([1 127],numMSDUs,1);


%Set the oversampling factor to 1.5 to generate the waveform at 30 MHz for transmission.
osf = 1.5;

sampleRate = wlanSampleRate(nonHTcfg); % Nominal sample rate in Hz

% Generate baseband NonHT packets separated by idle time
txWaveform = wlanWaveformGenerator(data,nonHTcfg, NumPackets=numMSDUs,IdleTime=20e-6, ScramblerInitialization=scramblerInitialization, OversamplingFactor=osf);

%Configure SDR for Transmission
%If using an SDR, set the transmitter gain parameter (txGain) to reduce transmission quality and impair the received waveform.
%Create an sdrTransmitter object using the sdrtx function. Set the center frequency, sample rate, and gain to the corresponding properties of the sdrTransmitter object. 
%For an 802.11a signal on channel 5 in the 2.4 GHz frequency band, the corresponding center frequency is 2.432 GHz as defined in section 16.3.6.3 of the IEEE Std 802.11-2016.
%The sdrTransmitter object uses the transmit repeat functionality to transmit the baseband WLAN waveform in a loop from the double data rate (DDR) memory on the SDR.
%The transmitRepeat function transfers the baseband WLAN packets with idle time to the SDR, and stores the signal samples in hardware memory. The example then transmits the waveform continuously over the air until the release of the transmit object.

if strcmpi(channel,"OverTheAir")

    % Transmitter properties
    sdrTransmitter = sdrtx(deviceName);
    sdrTransmitter.BasebandSampleRate = sampleRate*osf;
    sdrTransmitter.CenterFrequency = wlanChannelFrequency(channelNumber,frequencyBand);
    sdrTransmitter.Gain = txGain;
    
    % Pass the SDR I/O directly to host skipping FPGA on Zynq Radio or USRP
    % Embedded Series Radio
    if ~strcmpi(deviceName,"Pluto")
        sdrTransmitter.ShowAdvancedProperties = true;
        sdrTransmitter.BypassUserLogic = true;
    end

    fprintf('\nGenerating WLAN transmit waveform:\n')

    % Scale the normalized signal to avoid saturation of RF stages
    powerScaleFactor = 0.8;
    txWaveform = txWaveform.*(1/max(abs(txWaveform))*powerScaleFactor);

    % Transmit RF waveform
    t1 = datetime('now');

    transmitRepeat(sdrTransmitter,txWaveform);

    t2 = datetime('now');
    dt = between(t1,t2,'time');

    fprintf("Transmission finished\n")
    release(sdrTransmitter);
end

fprintf('Transmit Time started at : %s\n',t1);
fprintf('Transmit Time completed at : %s\n',t2);
fprintf('Transmission Time length : %s\n',dt);

% save results to txt file
filename = strcat('WLAN_TX_', datestr(t1,'yyyymmdd_HHMMSS'), '.txt'); % Create filename with start time t1
fileID = fopen(filename, 'w'); % Open file in write mode
fprintf(fileID, 'Transmit Time started at: %s\n', datestr(t1)); 
fprintf(fileID, 'Transmit Time completed at: %s\n', datestr(t2)); 
fprintf(fileID,'Transmission Time length: %s\n', char(dt));
fclose(fileID);

