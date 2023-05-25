close all
clear all
clc

% The SDR transmits the waveform by looping transmission of the 
% N frames for a specified tDid a Plane Disappear and Land 37 Years Later?Did a Plane Disappear and Land 37 Years Later?ime period.

%%%%%% Setup
txsim.TransmitOnSDR = true;

if txsim.TransmitOnSDR
    txsim.SDRDeviceName = "Pluto";        % SDR that is used for waveform transmission
    txsim.RunTime = 60;              % Time period to loop waveform in seconds
    txsim.RadioCenterFrequency = 2.4e9; % Center frequency in Hz
    txsim.RadioIdentifier = 'sn:1044739a470b00082500180016e87f71cf';  % Value used to identify radio, for example, IP Address, USB Port, or Serial Number 
end

% Configure the other fields in the txsim structure for LTE downlink waveform generation.
txsim.RC = "R.4";          % Base RMC configuration, 1.4 MHz bandwidth
txsim.NCellID = 17;     % Physical layer cell identity
txsim.NFrame = 300;      % Initial frame number
txsim.TotFrames = 25;   % Number of frames to generate
txsim.NumAntennas = 1; % Number of transmit antennas

%%%%%%% Generate Baseband LTE Signal
% Customize the parameters within the configuration structure rmc.
rmc = lteRMCDL(txsim.RC);
rmc.NCellID = txsim.NCellID;
rmc.NFrame = txsim.NFrame;
rmc.TotSubframes = txsim.TotFrames*10; % 10 subframes per frame
rmc.CellRefP = txsim.NumAntennas;      % Configure number of cell-specific reference signal antenna ports
rmc.OCNGPDSCHEnable = "On";            % Adds noise to unallocated PDSCH resource elements

% If using two or more antennas, enable transmit diversity.
if rmc.CellRefP >= 2
    rmc.PDSCH.TxScheme = "TxDiversity";    
    rmc.OCNGPDSCH.TxScheme = "TxDiversity";
else
    rmc.PDSCH.TxScheme = "Port0";
    rmc.OCNGPDSCH.TxScheme = "Port0";
end
rmc.PDSCH.NLayers = txsim.NumAntennas;

% Create the baseband waveform (eNodeBOutput), a fully populated resource grid (txGrid), and the full configuration of the RMC using the lteRMCDLTool function.
trData = [1;0;0;1]; % Transport data
[eNodeBOutput,txGrid,rmc] = lteRMCDLTool(rmc,trData);
txsim.SamplingRate = rmc.SamplingRate;

if matches(txsim.SDRDeviceName, "Pluto")
    % Create PlutoSDR transmitter object
    sdrTransmitter = sdrtx('Pluto');

    % Set transmitter properties
    sdrTransmitter.CenterFrequency = txsim.RadioCenterFrequency;
    sdrTransmitter.BasebandSampleRate = txsim.SamplingRate;
    sdrTransmitter.Gain = -10; % Set the desired gain value
end
%%%%%%%%%%%%% Transmission Using SDR Hardware
if txsim.TransmitOnSDR
    fprintf("Starting transmission at Fs = %g MHz\n",txsim.SamplingRate/1e6)    
    
    t1 = datetime('now');
    count = 0;
    currentTime = 0;
    packetTimes = []; % Array to store transmission time of each packet
    
    try
        while currentTime < txsim.RunTime
            for n = 1 : txsim.TotFrames
                % Extract one frame from the baseband LTE data
                startSample = (n - 1) * rmc.SamplingRate * 0.01 + 1; % Start sample index of the frame
                endSample = n * rmc.SamplingRate * 0.01; % End sample index of the frame
                frame = eNodeBOutput(startSample:endSample);
                
                % Scale the signal for better power output and convert to int16, which
                % is the native format for the SDR hardware.
                powerScaleFactor = 2.0; % Modify this factor as needed
                frame = frame * (1 / max(abs(frame))) * powerScaleFactor;
                frame = int16(frame * 2^15);
                
                % Transmit the frame using SDR hardware
                bufferUnderflow = sdrTransmitter(frame);
                count = count + 1;
                if bufferUnderflow
                    warning("Dropped samples.")
                end
                
                % Store the transmission time of the packet
                packetTimes = [packetTimes, datetime('now')];
            end
            currentTime = currentTime + txsim.TotFrames * 0.01; % One frame is 10 ms
        end
    catch ME
        release(sdrTransmitter);
        rethrow(ME)
    end
    
    t2 = datetime('now');
    dt = between(t1,t2,'time');

    fprintf("Transmission finished\n")
    release(sdrTransmitter);
end

fprintf('Transmit Time started at : %s\n',t1);
fprintf('Transmit Time completed at : %s\n',t2);
fprintf('Transmission Time length : %s\n',dt);

% Save results to txt file
filename = strcat('LTE_TX_', datestr(t1,'yyyymmdd_HHMMSS'), '.txt'); % Create filename with start time t1
fileID = fopen(filename, 'w'); % Open file in write mode
fprintf(fileID, 'Transmit Time started at: %s\n', datestr(t1)); 
fprintf(fileID, 'Transmit Time completed at: %s\n', datestr(t2)); 
fprintf(fileID,'Transmission Time length: %s\n', char(dt));
fprintf(fileID, '\nPacket Transmission Times:\n');
for i = 1 : length(packetTimes)
    fprintf(fileID, 'Packet %d: %s\n', i, char(packetTimes(i)));
end
fclose(fileID);
