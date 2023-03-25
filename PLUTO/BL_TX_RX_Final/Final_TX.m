clear;
clc;

%% Generating Bluetooth Low Energy waveform
% Bluetooth Low Energy configuration
sps = 8;
numPackets= 23;
messageLen = 2000;  % Length of message in bits  
% Payload: Input message bits including both PDU and CRC. 
% The maximum message size is 2080 bits.

% input bit source:
channelIndex = randi([0 39],1,1);       % Channel index decimal value
channelBW = 2e6;                        % Channel spacing (Hz) as per standard
phyMode = 'LE1M';                       % Select one mode from the set {'LE1M','LE2M','LE500K','LE125K'};
message = randi([0 1],messageLen,1);    % Message bits generation Input message bits, specified as a binary-valued... 
                                        % column vector of numerical or logical values. This input contains the
                                        % protocol data unit (PDU) and cyclic redundancy
                                        % check (CRC) data. The maximum length of this value is 2088 bits

% Define symbol rate based on the PHY mode  
if any(strcmp(phyMode,{'LE1M','LE500K','LE125K'}))
    symbolRate = 1e6;
else
    symbolRate = 2e6;
end

Fs = sps * symbolRate; 			 % Specify the sample rate of the waveform in Hz. 

% channel Index                       % range [0, 39]   For data channels, this value must be in the range [0, 36]            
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


% Generation
    waveform = bleWaveformGenerator(message,...
        'Mode',phyMode,...
        'SamplesPerSymbol',sps,...
        'ChannelIndex',channelIndex,...
        'AccessAddress',accessAddress);



 %% Visualize

% % Spectrum Analyzer
specAn = spectrumAnalyzer('Method','welch', ...
    'SpectrumType','Power density', ...
    'SampleRate',Fs);

% Create a time scope object  ....> Display time-domain signals
timeScope = timescope('SampleRate', Fs,'TimeSpanSource','Auto',...
    'ShowLegend',true);


%% Transmit waveform over the air

plutoTx = comm.SDRTxPluto(RadioID='usb:0');
plutoTx.CenterFrequency = 2.45e9;
plutoTx.Gain = -30;
plutoTx.BasebandSampleRate = Fs;
plutoTx.ShowAdvancedProperties = true;
plutoTx.FrequencyCorrection = 0;
plutoTx.SamplesPerFrame = 100;

%% Transmit each packet: Record the transmission time of each packet
 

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
     
    specAn.FrequencyOffset = channelBW*channelIndex;
    specAn.Title = ['Spectrum of ',phyMode,' Waveform for Channel Index = ', num2str(channelIndex)];

    tic
    while toc < 0.5 % To hold the spectrum for 0.5 seconds
        specAn(waveform);
    end

    % Plot the generated waveform
    timeScope.Title = ['Bluetooth LE ',phyMode,' Waveform for Channel Index = ', num2str(channelIndex)];
    timeScope(waveform); 

end
timesending2= clock; 

% Display the transmission time
%fprintf('Packet Transmission time: %f seconds.\n', transmissionTime);
fprintf('Transmitting completed Time : %f \n',timesending2);
%save to txt file
writematrix(timesending2,'tx_table.txt',"Delimiter",'tab');
type 'tx_table.txt'


%% Stop transmission:
pause(20);
release(plutoTx);
fprintf('Transmission stopped.\n')

%Hide the scope window.
if(isVisible(timeScope))
    hide(timeScope)
end