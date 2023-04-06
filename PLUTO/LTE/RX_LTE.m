close all;
clear all;
clc;

%%%%%% Setup
rxsim.ReceiveOnSDR = true;

if rxsim.ReceiveOnSDR
    rxsim.SDRDeviceName = "Pluto";        % SDR that is used for waveform reception
    rxsim.RadioIdentifier = 'sn:1044739a470b00082500180016e87f71cf';     % Value used to identify radio, for example, IP address, USB port, or serial number
    rxsim.RadioSampleRate = 1.92e6;      % Configured for 1.92e6 Hz capture bandwidth
    rxsim.RadioCenterFrequency = 2450000000; % Center frequency in Hz
    rxsim.FramesPerCapture = 8;     % Number of contiguous LTE frames to capture
    rxsim.NumCaptures = 1;          % Number of captures for the SDR to perform
    rxsim.NumAntennas = 1;          % Number of receive antennas

    % Derived parameter
    captureTime = (rxsim.FramesPerCapture + 1)* 10e-3; % Increase capture frame by 1 to account for a full frame not being captured
end


%%Configure SDR Hardware
if rxsim.ReceiveOnSDR
    if matches(rxsim.SDRDeviceName, ["AD936x", "FMCOMMS5", "Pluto", "E3xx"])
        sdrReceiver = sdrrx( ...
            rxsim.SDRDeviceName, ...
            CenterFrequency=rxsim.RadioCenterFrequency, ...
            BasebandSampleRate=rxsim.RadioSampleRate);
        if matches(rxsim.SDRDeviceName, ["AD936x", "FMCOMMS5", "E3xx"])
            sdrReceiver.ShowAdvancedProperties = true;
            sdrReceiver.BypassUserLogic = true;
            sdrReceiver.IPAddress = rxsim.RadioIdentifier;
        else
            sdrReceiver.RadioID = rxsim.RadioIdentifier;
        end
    else
        % For the USRP SDRs
        sdrReceiver = comm.SDRuReceiver(...
            Platform=rxsim.SDRDeviceName,...
            CenterFrequency=rxsim.RadioCenterFrequency);
        [sdrReceiver.MasterClockRate, sdrReceiver.DecimationFactor] = ...
            hGetUSRPRateInformation(rxsim.SDRDeviceName,rxsim.RadioSampleRate);
        if matches(rxsim.SDRDeviceName, ["B200", "B210"])
            % Change the serial number as needed for USRP B200/B210
            sdrReceiver.SerialNum = rxsim.RadioIdentifier;
        else
            sdrReceiver.IPAddress = rxsim.RadioIdentifier;
        end
        sdrReceiver.EnableBurstMode = true;
        sdrReceiver.SamplesPerFrame = 10e-3*rxsim.RadioSampleRate;
        sdrReceiver.NumFramesInBurst = rxsim.FramesPerCapture + 1; % Increase capture frame by 1 to account for a full frame not being captured
    end
    sdrReceiver.OutputDataType = "double";
    numSamplesToCapture = ceil(captureTime*rxsim.RadioSampleRate);
    sdrReceiver.ChannelMapping = 1:rxsim.NumAntennas;
end

%Set up the spectrum analyzer to display the received waveform. 
spectrumScope = spectrumAnalyzer( ...
    SampleRate=rxsim.RadioSampleRate, ...
    SpectrumType="power-density", ...
    Title="Baseband LTE Signal Spectrum", ...
    YLabel="Power Spectral Density");


%%LTE Setup 
enb.DuplexMode = "FDD";
enb.CyclicPrefix = "Normal";
enb.CellRefP = 4;

%he sample rate of the signal controls the captured bandwidth and the number of RBs in the waveform. The example uses a lookup table to determine the number of RBs.
% Bandwidth: {1.4 MHz, 3 MHz, 5 MHz, 10 MHz, 20 MHz}
SampleRateLUT = [1.92 3.84 7.68 15.36 30.72]*1e6;
NDLRBLUT = [6 15 25 50 100];
enb.NDLRB = NDLRBLUT(SampleRateLUT==rxsim.RadioSampleRate);
if rxsim.ReceiveOnSDR
    fprintf("\nSDR hardware sampling rate configured to capture %d LTE RBs.\n",enb.NDLRB);
end


%The cec structure controls the channel estimation parameters. To minimize the effect of noise on pilot estimates, use a conservative 9-by-9 pilot averaging window.
cec.FreqWindow = 9;               % Frequency averaging window in resource elements (REs)
cec.TimeWindow = 9;               % Time averaging window in REs
cec.InterpType = "Cubic";         % Cubic interpolation
cec.PilotAverage = "UserDefined"; % Pilot averaging method
cec.InterpWindow = "Centred";     % Interpolation windowing method
cec.InterpWinSize = 3;            % Interpolate up to 3 subframes simultaneously


%%Signal Capture and Processing
%Set up the constellation diagram viewer for equalized PDCCH symbols and the figure handle for the channel estimate plots.
constellation = comm.ConstellationDiagram("Title","Equalized PDCCH Symbols") ;
channelEstimatePlot = figure("Visible","Off");

%Store the default decoding parameters.
enbDefault = enb;
samplesPerFrame = 10e-3*rxsim.RadioSampleRate; % LTE frame period is 10 ms


%Perform LTE receiver processing.
t3 = datetime('now');

% Initialize counter variables
TotalCnt = 0;
CorrectCnt = 0;

for i = 1:rxsim.NumCaptures 
    % Set default LTE parameters
    enb = enbDefault;

    % rxWaveform holds |rxsim.FramesPerCapture| number of consecutive
    % frames worth of contiguous baseband LTE samples.
    if rxsim.ReceiveOnSDR
        % SDR Capture
        fprintf("\nStarting a new RF capture.\n")
        rxWaveform = captureWaveform(sdrReceiver,numSamplesToCapture);
    else
        rxWaveform = rx.capturedData(:,:,i);
    end

    % Show power spectral density of captured burst
    spectrumScope(rxWaveform);
    release(spectrumScope);

    % Perform frequency offset correction
    frequencyOffset = lteFrequencyOffset(enb,rxWaveform);
    rxWaveform = lteFrequencyCorrect(enb,rxWaveform,frequencyOffset);
    fprintf("Corrected a frequency offset of %g Hz.\n",frequencyOffset)

    % Perform the blind cell search to obtain cell identity and timing
    % offset Use "PostFFT" secondary synchronization signal (SSS) detection
    % method to improve speed
    cellSearch.SSSDetection = "PostFFT";
    cellSearch.MaxCellCount = 1;
    [NCellID,frameOffset] = lteCellSearch(enb,rxWaveform,cellSearch);
    fprintf("Detected a cell identity of %i.\n", NCellID);
    enb.NCellID = NCellID; % From lteCellSearch

    % Sync the captured samples to the start of an LTE frame, and trim off
    % any samples that are part of an incomplete frame.
    rxWaveform = rxWaveform(frameOffset+1:end,:);
    tailSamples = mod(length(rxWaveform),samplesPerFrame);
    rxWaveform = rxWaveform(1:end-tailSamples,:);
    enb.NSubframe = 0;

    % OFDM demodulation
    rxGrid = lteOFDMDemodulate(enb,rxWaveform);

    % Perform channel estimation
    [hest,nest] = lteDLChannelEstimate(enb,cec,rxGrid);

    sfDims = lteResourceGridSize(enb);
    Lsf = sfDims(2); % OFDM symbols per subframe
    LFrame = 10*Lsf; % OFDM symbols per frame
    numFullFrames = length(rxWaveform)/samplesPerFrame;
    
    TotalCnt=TotalCnt+ numFullFrames;

    % For each frame, decode the MIB and CFI
    for frame = 0:(numFullFrames-1)
        fprintf("\nPerforming MIB decode for frame %i of %i in burst...\n", ...
            frame+1,numFullFrames)

        % Extract subframe 0 from each frame of the received resource grid
        % and channel estimate.
        enb.NSubframe = 0;
        rxsf = rxGrid(:,frame*LFrame+(1:Lsf),:);
        hestsf = hest(:,frame*LFrame+(1:Lsf),:,:);

        % PBCH demodulation. Extract REs corresponding to the PBCH from the
        % received grid and channel estimate grid for demodulation. Assume
        % 4 cell-specific reference signals for PBCH decode as initially
        % the value is unknown.
        enb.CellRefP = 4;
        pbchIndices = ltePBCHIndices(enb);
        [pbchRx,pbchHest] = lteExtractResources(pbchIndices,rxsf,hestsf);
        [~,~,nfmod4,mib,CellRefP] = ltePBCHDecode(enb,pbchRx,pbchHest,nest);

        % If PBCH decoding is not successful, go to next iteration of for-
        % loop
        if ~CellRefP
            fprintf("  No PBCH detected for frame = %d.\n",frame);            
            continue;
        end

        % With successful PBCH decoding, decode the MIB and obtain system
        % information including system bandwidth
        enb = lteMIB(mib,enb);
        enb.CellRefP = CellRefP; % From ltePBCHDecode
        % Incorporate the nfmod4 value output from the function
        % ltePBCHDecode, as the NFrame value established from the MIB is
        % the system frame number modulo 4.
        enb.NFrame = enb.NFrame+nfmod4;
        fprintf("  Successful MIB Decode.\n")
        CorrectCnt=CorrectCnt+1;
        
        fprintf("  Frame number: %d.\n",enb.NFrame);        
                       
        % The eNodeB transmission bandwidth can be greater than the
        % captured bandwidth, so limit the bandwidth for processing
        enb.NDLRB = min(enbDefault.NDLRB,enb.NDLRB);

        % Process subframes within frame
        for sf = 0:9
            % Extract subframe
            enb.NSubframe = sf;
            rxsf = rxGrid(:,frame*LFrame+sf*Lsf+(1:Lsf));

            % Perform channel estimation with the correct number of
            % CellRefP
            [hestsf,nestsf] = lteDLChannelEstimate(enb,cec,rxsf);

            % Physical CFI channel (PCFICH) demodulation Extract REs
            % corresponding to the PCFICH from the received grid and
            % channel estimate for demodulation.
            pcfichIndices = ltePCFICHIndices(enb);
            [pcfichRx,pcfichHest] = lteExtractResources(pcfichIndices,rxsf,hestsf);
            [cfiBits,recsym] = ltePCFICHDecode(enb,pcfichRx,pcfichHest,nestsf);

            % CFI decoding
            enb.CFI = lteCFIDecode(cfiBits);
            fprintf("    Subframe %d, decoded CFI value: %d.\n",sf,enb.CFI);

            % PDCCH demodulation. Extract REs corresponding to the PDCCH
            % from the received grid and channel estimate for demodulation.
            pdcchIndices = ltePDCCHIndices(enb);
            [pdcchRx,pdcchHest] = lteExtractResources(pdcchIndices,rxsf,hestsf);
            [pdcchBits,pdcchEq] = ltePDCCHDecode(enb,pdcchRx,pdcchHest,nestsf);

            release(constellation);
            constellation(pdcchEq);
        end
        
        

        % Plot channel estimate between CellRefP 0 and the receive antenna
        focalFrameIdx = frame*LFrame+(1:LFrame);
        figure(channelEstimatePlot);
        surf(abs(hest(:,focalFrameIdx,1,1)));
        xlabel("OFDM Symbol Index");
        ylabel("Subcarrier Index");
        zlabel("Magnitude");
        title("Estimate of Channel Magnitude Frequency Response");
    end
end


t4 = datetime('now');
dt = between(t3,t4,'time');


if rxsim.ReceiveOnSDR
   release(sdrReceiver);
end
release(constellation);  % Release constellation diagram object

% Determine the PER
if TotalCnt
    per=1-(CorrectCnt/TotalCnt);
    fprintf('Frame error rate is %f.\n',per);
else
    fprintf('\n No LTE frames were detected.\n')
    per=1;
end


fprintf('The total number of LTE frames: %f\n',TotalCnt)
fprintf('The total number of successful decoded LTE frames: %f\n',CorrectCnt)
fprintf('receiving Time started at : %s\n',t3);
fprintf('receiving Time completed at : %s\n',t4);
fprintf('receiving Time length : %s\n',dt);

% save results to txt file
filename = strcat('LTE_RX_', datestr(t3,'yyyymmdd_HHMMSS'), '.txt'); % Create filename with start time t3
fileID = fopen(filename, 'w'); % Open file in write mode
fprintf(fileID, 'receiving Time started at: %s\n', datestr(t3)); 
fprintf(fileID, 'receiving Time completed at: %s\n', datestr(t4)); 
fprintf(fileID, 'receiving Time length: %s\n', char(dt));

fprintf(fileID,'The total number of LTE frames: %f\n',TotalCnt);
fprintf(fileID,'The total number of successful decoded LTE frames: %f\n',CorrectCnt);
fprintf(fileID, 'Frame error rate is %f.\n',per);

fclose(fileID);







