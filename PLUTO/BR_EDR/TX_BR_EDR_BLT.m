%% Bluetooth BR/EDR Baseband Waveform Generation and Visualization

%% To configure the Bluetooth waveform generator for basic rate transmission

cfg = bluetoothWaveformConfig;
cfg.Mode = 'BR'; % Mode of transmission as one of BR, EDR2M and EDR3M
cfg.PacketType = 'FHS';     % Packet type
cfg.SamplesPerSymbol = 60; % Samples per symbol
cfg.WhitenInitialization = [0;0;0;0;0;1;1]; % Whiten initialization

%% To generate the Bluetooth BR/EDR waveforms, use the bluetoothWaveformGenerator function.
payloadLength = getPayloadLength(cfg); % Payload length in bytes
octetLength = 8;
dataBits = randi([0 1],payloadLength*octetLength,1); % Generate random payload bits
txWaveform = bluetoothWaveformGenerator(dataBits,cfg); % Create Bluetooth waveform

%% Compute the Bluetooth packet duration corresponding to the generated Bluetooth symbols by using the bluetoothPacketDuration function. 
packetDuration = bluetoothPacketDuration(cfg.Mode,cfg.PacketType,payloadLength);

%% 

%The comm.PhaseFrequencyOffset System(TM) object is used to perform a frequency shift for Bluetooth BR/EDR waveforms 
% based on the channel number. In this example, the waveform is visualized by using the dsp.
% SpectrumAnalyzer (DSP System Toolbox) System object that selects a random channel number from the range 0 to 60 as sample rate 
% used in this example is 60 MHz.

symbolRate = 1e6; % Symbol rate
sampleRate = symbolRate * cfg.SamplesPerSymbol;
numChannels = 10; % Number of channels
filterSpan = 8*any(strcmp(cfg.Mode,{'EDR2M','EDR3M'})); % To meet the spectral mask requirements

% Create and configure frequency offset System object
pfo = comm.PhaseFrequencyOffset('SampleRate',sampleRate);

% Create and configure spectrum analyzer System object
scope = spectrumAnalyzer('ViewType','Spectrum and spectrogram',...
    'TimeResolutionSource','property', ...
    'TimeResolution',1e-5,...
    'SampleRate',sampleRate, ...
    'TimeSpanSource','Property',...
    'TimeSpan',2e-3, ...
    'FrequencyResolutionMethod','WindowLength',...
    'WindowLength',512, ...
    'AxesLayout','Horizontal', ...
    'YLimits',[-40 25], ...
    'AveragingMethod','running');

% Loop over the number of channels to visaulize the frequency shift
for packetIdx = 1:numChannels
    channelNum = randsrc(1,1,0:60); % Generate random channel number
    freqIndex = channelNum - 39; % To visualize as a two sided spectrum
    pfo.FrequencyOffset = freqIndex*symbolRate; % Frequency shift
    hoppedWaveform = pfo(txWaveform(1:(packetDuration+filterSpan)*cfg.SamplesPerSymbol));
    scope.Title = ['Spectrum of Bluetooth ',cfg.Mode,...
        ' Waveform for Channel Number = ', num2str(channelNum)];
    scope(hoppedWaveform);
end
% Release the System objects
release(scope);

%% Transmitter Processing

% Initialize the parameters required for signal sink
txCenterFrequency = 2.45e9;  % In Hz, varies between 2.402e9 to 2.480e9 with 1e6 spacing
txFrameLength     = length(txWaveform);
txNumberOfFrames  = 1e4;
bbFileName        = 'bluetoothBRCaptures.bb';

% The default signal sink is 'File'
signalSink = 'ADALM-PLUTO';

if strcmp(signalSink,'File')
    sigSink = comm.BasebandFileWriter('CenterFrequency',txCenterFrequency,...
        'Filename',bbFileName,...
        'SampleRate',sampleRate);
    sigSink(txWaveform); % Writing to a baseband file 'bluetoothBRCaptures.bb'
else % For 'ADALM-PLUTO'
    % Check if the pluto Hardware Support Package (HSP) is installed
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
    sigSink = sdrtx('Pluto',...
        'RadioID',           radioID,...
        'CenterFrequency',   txCenterFrequency,...
        'Gain',              0,...
        'SamplesPerFrame',   txFrameLength,...
        'BasebandSampleRate',sampleRate);
    % The transfer of baseband data to the SDR hardware is enclosed in a
    % try/catch block. This implies that if an error occurs during the
    % transmission, the hardware resources used by the SDR System object
    % are released.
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
        rethrow(ME);
    end
end

%End transmit package Time: 
t2 = datetime('now');
dt = between(t1,t2,'time');


% Release the signal sink
release(sigSink);

fprintf('Transmit Time started at : %s\n',t1);
fprintf('Transmit Time completed at : %s\n',t2);
fprintf('Transmission Time length : %s\n',dt);

% save results to txt file
filename = strcat('BR_EDR_BLT_TX_', datestr(t1,'yyyymmdd_HHMMSS'), '.txt'); % Create filename with start time t1
fileID = fopen(filename, 'w'); % Open file in write mode
fprintf(fileID, 'Transmit Time started at: %s\n', datestr(t1)); 
fprintf(fileID, 'Transmit Time completed at: %s\n', datestr(t2)); 
fprintf(fileID,'Transmission Time length: %s\n', char(dt));
fclose(fileID);
