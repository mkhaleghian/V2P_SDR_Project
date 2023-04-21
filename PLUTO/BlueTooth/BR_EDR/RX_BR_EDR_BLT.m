%% Bluetooth BR/EDR Waveform Reception Using SDR

clear all;
clc;


cfg = bluetoothPhyConfig;
cfg.SamplesPerSymbol=8; 
cfg.Mode = 'BR'; % Mode of transmission as one of BR, EDR2M and EDR3M
cfg.WhitenInitialization = [0;0;0;0;0;1;1]; % Whiten initialization



% The default signal source is 'File'
signalSource = 'ADALM-PLUTO';

bbSymbolRate = 1e6; % 1 MSps
% Check if the ADALM-PLUTO Hardware Support Package (HSP) is installed
 if isempty(which('plutoradio.internal.getRootDir'))
        error(message('comm_demos:common:NoSupportPackage', ...
                      'Communications Toolbox Support Package for ADALM-PLUTO Radio',...
                      ['<a href="https://www.mathworks.com/hardware-support/' ...
                      'adalm-pluto-radio.html">ADALM-PLUTO Radio Support From Communications Toolbox</a>']));
 end

 connectedRadios = findPlutoRadio; % Discover ADALM-PLUTO radio(s) connected to your computer
 radioID = connectedRadios(1).RadioID;    
 rxCenterFrequency = 2.4e9;  % In Hz, choose between 2.402e9 to 2.480e9 with 1e6 spacing
 bbSampleRate = bbSymbolRate * cfg.SamplesPerSymbol;

    sigSrc = sdrrx('Pluto',...
        'RadioID',             radioID,...
        'CenterFrequency',     rxCenterFrequency,...
        'BasebandSampleRate',  bbSampleRate,...
        'SamplesPerFrame',     1e6,...
        'GainSource',         'Manual',...
        'Gain',                25,...
        'OutputDataType',     'double');    

    



% The transmitted waveforms are captured as a burst
dataCaptures = sigSrc();

% Setup spectrum viewer
spectrumScope = spectrumAnalyzer('Method','welch', ...
    'SampleRate',       bbSampleRate,...
    'SpectrumType',     'Power density', ...
    'SpectralAverages', 10, ...
    'YLimits',          [-130 -30], ...
    'Title',            'Received Baseband Bluetooth Signal Spectrum', ...
    'YLabel',           'Power spectral density');

%set clock 
t3 = datetime('now');

% Show power spectral density of the received waveform
spectrumScope(dataCaptures);

% Bluetooth practical receiver
[decBits,decodedInfo,pktStatus] = helperBluetoothPracticalReceiver(dataCaptures,cfg);

% Get the number of detected packets
pktCount = length(pktStatus);
disp(['Number of Bluetooth packets detected: ' num2str(pktCount)])

% get the receive end time 
t4 = datetime('now');
dt = between(t3,t4,'time');

fprintf('receiving Time started at : %s\n',t3);
fprintf('receiving Time completed at : %s\n',t4);
fprintf('receiving Time length : %s\n',dt);

% Get the decoded packet statistics
displayFlag = true; % set true, to display the decoded packet statistics  
if(displayFlag && (pktCount~=0))
    decodedInfoPrint = decodedInfo;
    for ii = 1:pktCount
        if(pktStatus(ii))
            decodedInfoPrint(ii).PacketStatus = 'Success';
        else
            decodedInfoPrint(ii).PacketStatus = 'Fail';
        end
    end
    packetInfo = struct2table(decodedInfoPrint,'AsArray',1);
    fprintf('Decoded Bluetooth packet(s) information: \n \n')
    disp(packetInfo);
end


% Get the packet error rate performance metrics
if(pktCount)
    pktErrCount = sum(~pktStatus);
    pktErrRate = pktErrCount/pktCount;
    disp(['Simulated Mode: ' cfg.Mode ', '...
        'Packet error rate: ',num2str(pktErrRate)])
end


% Release the signal source
release(sigSrc);
disp('Receiver stopped.');

filename = strcat('BR_EDR_BLT_RX_', datestr(t3,'yyyymmdd_HHMMSS'), '.txt'); % Create filename with start time t3
fileID = fopen(filename, 'w'); % Open file in write mode
fprintf(fileID, 'receiving Time started at: %s\n', datestr(t3)); 
fprintf(fileID, 'receiving Time completed at: %s\n', datestr(t4)); 
fprintf(fileID, 'receiving Time length: %s\n', char(dt));

fprintf(fileID, 'The total number of detected BR_EDR Bluetooth packets: %f\n',pktCount);
%fprintf(fileID, 'The total number of Successful decoded BR_EDR Bluetooth packets: %f\n',(pktCount-pktErrCount));
%fprintf(fileID, 'Packet error rate is %f.\n',pktErrRate);


fclose(fileID);


