import adi
import numpy as np
import matplotlib.pyplot as plt
import time
from matlab import double as matlab_double

% Create radio object
sdr = adi.Pluto();

% Configure properties
sdr.rx_rf_bandwidth = 4000000;
sdr.gain = 70;

% Generate LTE signal
def lte_generate_signal(sample_rate):
    % Generate a baseband waveform using the LTE Toolbox
    config = lteTestModel('1.1', '5MHz');
    config.TotSubframes = 100;
    waveform, tmgrid, tmconfig = lteTestModelTool(config);

    % Convert the baseband waveform to RF waveform
    rf_waveform = np.fft.ifft(waveform);
    rf_waveform *= 2**14

    return rf_waveform

% Transmit LTE signal
for i in range(20):
    samples = lte_generate_signal(sdr.sample_rate);
    sdr.tx(samples)

% Visualize LTE signal
plt.plot(samples)
plt.show()

% Count the time of transmitting
start_time = time.time();

for i in range(20):
    samples = lte_generate_signal(sdr.sample_rate);
    sdr.tx(samples)

end_time = time.time();

total_time = end_time - start_time;

print("Total time of transmitting:", total_time)

% Set up the SDR receiver
rx = hSDRReceiver("Pluto");
rx.CenterFrequency = 3.4e9;
rx.SampleRate = 30.72e6;
rx.Gain = 70;

% Specify the number of contiguous 5G frames to capture
framesToCapture = 1;

% Calculate capture duration based on frame duration
frameDuration = milliseconds(10);
captureDuration = frameDuration * (framesToCapture + 1);

% Initiate waveform capture
t3 = datetime('now');
rxWaveform = capture(rx, captureDuration);
t4 = datetime('now');
dt = between(t3, t4, 'time');

% Plot the power spectral density (PSD) of the received signal
spectrumPlotRx = spectrumAnalyzer;
spectrumPlotRx.SampleRate = rx.SampleRate;
spectrumPlotRx.SpectrumType = "Power density";
spectrumPlotRx.YLabel = "PSD";
spectrumPlotRx.Title = "Received Signal Spectrum";
spectrumPlotRx(rxWaveform);

% Measure EVM of Received Waveform
cfgDL = hNRReferenceWaveformGenerator(rc, bw, scs, dm).Config;

cfg = struct();
cfg.PlotEVM = true;
cfg.DisplayEVM = true;
cfg.Label = rc;
cfg.SampleRate = rx.SampleRate;
cfg.IQImbalance = true;
cfg.TargetRNTIs = rnti;
cfg.CorrectCoarseFO = true;
cfg.CorrectFineFO = true;

[evmInfo, eqSym, refSym] = hNRDownlinkEVM(cfgDL, rxWaveform, cfg);

% Save results to a text file
filename = strcat('5G_RX_', datestr(t3, 'yyyymmdd_HHMMSS'), '.txt');
fileID = fopen(filename, 'w');
fprintf(fileID, 'Receiving Time started at: %s\n', datestr(t3));
fprintf(fileID, 'Receiving Time completed at: %s\n', datestr(t4));
fprintf(fileID, 'Receiving Time length: %s\n', char(dt));
fclose(fileID);