%% Bluetooth LE Waveform Reception Using SDR
%% HELP  

%After extracting the packet from the received signal and decoding the data,
% the function helperBLEPhyBitRecover checks for a valid CRC (cyclic redundancy check)
% by computing the CRC for the received packet and comparing it with
% the CRC transmitted in the packet. If the computed CRC matches
% the transmitted CRC, the packet is considered valid and the
% CRC counter is incremented.
% 
% 
% The length of the transmitted CRC depends on the PHY mode and is
% specified in the bleParam input structure to the function.
% If the computed CRC does not match the transmitted CRC, the packet is
% considered invalid and the function does not increment the CRC counter.
%


%% Initialize the Receiver Parameters
clear all;
clc;
phyMode = 'LE1M';
bleParam = helperBLEReceiverConfig(phyMode);

%% Signal Source
signalSource = 'ADALM-PLUTO'; % The default signal source is 'File'

if strcmp(signalSource,'File')
    switch bleParam.Mode
        case 'LE1M'
            bbFileName = 'bleCapturesLE1M.bb';
        case 'LE2M'
            bbFileName = 'bleCapturesLE2M.bb';
        case 'LE500K'
            bbFileName = 'bleCapturesLE500K.bb';
        case 'LE125K'
            bbFileName = 'bleCapturesLE125K.bb';
        otherwise
            error('Invalid PHY transmission mode. Valid entries are LE1M, LE2M, LE500K and LE125K.');
    end
    sigSrc = comm.BasebandFileReader(bbFileName);
    sigSrcInfo = info(sigSrc);
    sigSrc.SamplesPerFrame = sigSrcInfo.NumSamplesInData;
    bbSampleRate = sigSrc.SampleRate;
    bleParam.SamplesPerSymbol = bbSampleRate/bleParam.SymbolRate;

elseif strcmp(signalSource,'ADALM-PLUTO')

    % First check if the HSP exists
    if isempty(which('plutoradio.internal.getRootDir'))
        error(message('comm_demos:common:NoSupportPackage', ...
            'Communications Toolbox Support Package for ADALM-PLUTO Radio',...
            ['<a href="https://www.mathworks.com/hardware-support/' ...
            'adalm-pluto-radio.html">ADALM-PLUTO Radio Support From Communications Toolbox</a>']));
    end

    bbSampleRate = bleParam.SymbolRate * bleParam.SamplesPerSymbol;
    sigSrc = sdrrx('Pluto',...
        'RadioID',             'usb:0',...
        'CenterFrequency',     2.45e9,...
        'BasebandSampleRate',  bbSampleRate,...
        'SamplesPerFrame',     1e7,...
        'GainSource',         'Manual',...
        'Gain',                25,...
        'OutputDataType',     'double');
else
    error('Invalid signal source. Valid entries are File and ADALM-PLUTO.');
end

% Setup spectrum viewer
spectrumScope = spectrumAnalyzer( ...
    'Method',           'welch', ...
    'SampleRate',       bbSampleRate,...
    'SpectrumType',     'Power density', ...
    'SpectralAverages', 10, ...
    'YLimits',          [-130 -20], ...
    'Title',            'Received Baseband Bluetooth LE Signal Spectrum', ...
    'YLabel',           'Power spectral density');


%% Capture the Bluetooth LE Packets

%set clock 
t3 = datetime('now');

% The transmitted waveform is captured as a burst
dataCaptures = sigSrc();

% Show power spectral density of the received waveform
spectrumScope(dataCaptures);

%% Receiver Processing

% Initialize System objects for receiver processing
agc = comm.AGC('MaxPowerGain',20,'DesiredOutputPower',2);

freqCompensator = comm.CoarseFrequencyCompensator('Modulation','OQPSK', ...
    'SampleRate',bbSampleRate,...
    'SamplesPerSymbol',2*bleParam.SamplesPerSymbol,...
    'FrequencyResolution',100);

prbDet = comm.PreambleDetector(bleParam.RefSeq,'Detections','First');

% Initialize counter variables
pktCnt = 0;
crcCnt = 0;
displayFlag = false; % true if the received data is to be printed

% Loop to decode the captured Bluetooth LE samples
while length(dataCaptures) > bleParam.MinimumPacketLen

    % Consider two frames from the captured signal for each iteration
    startIndex = 1;
    endIndex = min(length(dataCaptures),2*bleParam.FrameLength);
    rcvSig = dataCaptures(startIndex:endIndex);

    rcvAGC = agc(rcvSig); % Perform AGC
    rcvDCFree = rcvAGC - mean(rcvAGC); % Remove the DC offset
    rcvFreqComp = freqCompensator(rcvDCFree); % Estimate and compensate for the carrier frequency offset
    rcvFilt = conv(rcvFreqComp,bleParam.h,'same'); % Perform gaussian matched filtering

    % Perform frame timing synchronization
    [~, dtMt] = prbDet(rcvFilt);
    release(prbDet)
    prbDet.Threshold = max(dtMt);
    prbIdx = prbDet(rcvFilt);

    % Extract message information
    [cfgLLAdv,pktCnt,crcCnt,remStartIdx] = helperBLEPhyBitRecover(rcvFilt,...
        prbIdx,pktCnt,crcCnt,bleParam);

    % Remaining signal in the burst captures
    dataCaptures = dataCaptures(1+remStartIdx:end);

    % Display the decoded information
    if displayFlag && ~isempty(cfgLLAdv)
        fprintf('Advertising PDU Type: %s\n',cfgLLAdv.PDUType);
        fprintf('Advertising Address: %s\n',cfgLLAdv.AdvertiserAddress);
    end
    % Release System objects
    release(freqCompensator)
    release(prbDet)
end
%End received package Time: 
t4 = datetime('now');
dt = between(t3,t4,'time');

% Release the signal source
release(sigSrc)

% Determine the PER
if pktCnt
    per = 1-(crcCnt/pktCnt);
    fprintf('Packet error rate for %s mode is %f.\n',bleParam.Mode,per);
else
    fprintf('\n No Bluetooth LE packets were detected.\n')
    per=1;
end

fprintf('The total number of detected Bluetooth LE packets: %f\n',pktCnt)
fprintf('The total number of Bluetooth LE packets for which CRC passes: %f\n',crcCnt)

fprintf('receiving Time started at : %s\n',t3);
fprintf('receiving Time completed at : %s\n',t4);
fprintf('receiving Time length : %s\n',dt);

% save results to txt file
filename = strcat('LE_RX_', datestr(t3,'yyyymmdd_HHMMSS'), '.txt'); % Create filename with start time t3
fileID = fopen(filename, 'w'); % Open file in write mode
fprintf(fileID, 'receiving Time started at: %s\n', datestr(t3)); 
fprintf(fileID, 'receiving Time completed at: %s\n', datestr(t4)); 
fprintf(fileID, 'receiving Time length: %s\n', char(dt));

fprintf(fileID, 'The total number of detected Bluetooth LE packets: %f\n',pktCnt);
fprintf(fileID, 'The total number of Bluetooth LE packets for which CRC passes: %f\n',crcCnt);
fprintf(fileID, 'Packet error rate is %f.\n',per);


fclose(fileID);










