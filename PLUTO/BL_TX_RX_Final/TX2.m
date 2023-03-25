%% Initialize Parameters for Waveform Generation
clear;
clc;
% Specify the input parameters for generating Bluetooth LE waveform
numPackets = 10;    % Number of packets to generate  ----Frame
sps = 16;           % Samples per symbol
messageLen = 2000;  % Length of message in bits

phyMode = 'LE1M';   % Select one mode from the set {'LE1M','LE2M','LE500K','LE125K'};
channelBW = 2e6;    % Channel spacing (Hz) as per standard
% Define symbol rate based on the PHY mode
if any(strcmp(phyMode,{'LE1M','LE500K','LE125K'}))
    symbolRate = 1e6;
else
    symbolRate = 2e6;
end

Fs = sps * symbolRate; 	 % Specify the sample rate of the waveform in Hz

%% Create Objects for Visualization

specAn = spectrumAnalyzer('Method','welch', ...
    'SpectrumType','Power density', ...
    'SampleRate',symbolRate*sps);

% Create a time scope object  ....> Display time-domain signals
timeScope = timescope('SampleRate', symbolRate*sps,'TimeSpanSource','Auto',...
    'ShowLegend',true);

%% Transmit waveform over the air
plutoTx = comm.SDRTxPluto(RadioID='usb:0');
plutoTx.CenterFrequency = 2.45e9;
plutoTx.Gain = -30;
plutoTx.BasebandSampleRate = Fs;
plutoTx.ShowAdvancedProperties = true;
plutoTx.FrequencyCorrection = 0;
plutoTx.SamplesPerFrame = 100; 
%% Waveform Generation and Visualization

% Loop over the number of packets, generating a Bluetooth LE waveform and
% plotting the waveform spectrum
format shortg;
timesending1= clock;

rng default;
for packetIdx = 1:numPackets
    message = randi([0 1],messageLen,1);    % Message bits generation
    channelIndex = randi([0 39],1,1);       % Channel index decimal value

    if(channelIndex >=37)
        % Default access address for periodic advertising channels
        accessAddress = [0 1 1 0 1 0 1 1 0 1 1 1 1 1 0 1 1 0 0 ...
            1 0 0 0 1 0 1 1 1 0 0 0 1]';
    else
        % Random access address for data channels Ideally, this access
        % address value should meet the requirements specified in Section
        % 2.1.2 of volume 6 of the Bluetooth Core Specification.
        accessAddress = [0 0 0 0 0 0 0 1 0 0 1 0 0 ...
            0 1 1 0 1 0 0 0 1 0 1 0 1 1 0 0 1 1 1]';
    end

    waveform = bleWaveformGenerator(message,...
        'Mode',phyMode,...
        'SamplesPerSymbol',sps,...
        'ChannelIndex',channelIndex,...
        'AccessAddress',accessAddress);

    specAn.FrequencyOffset = channelBW*channelIndex;
    specAn.Title = ['Spectrum of ',phyMode,' Waveform for Channel Index = ', num2str(channelIndex)];

    tic
    while toc < 0.5 % To hold the spectrum for 0.5 seconds
        specAn(waveform);
    end

%--------------------------------------------------
    
    transmitRepeat(plutoTx, waveform);
    pause(0.1);

%------------------------------------------------------------


    % Plot the generated waveform
    timeScope.Title = ['Bluetooth LE ',phyMode,' Waveform for Channel Index = ', num2str(channelIndex)];
    timeScope(waveform);
end

timesending2= clock;
fprintf('Transmitting completed Time : %f \n',timesending2);
%save to txt file
%writematrix(timesending2,'tx_table.txt',"Delimiter",'tab');
%type 'tx_table.txt'

%% Stop transmission:
pause(10);
release(plutoTx);
fprintf('Transmission stopped.\n')