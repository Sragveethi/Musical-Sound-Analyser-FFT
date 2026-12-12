classdef SoundAnalyserApp < matlab.apps.AppBase

    properties (Access = public)
        UIFigure        matlab.ui.Figure
        ModeDropDown    matlab.ui.control.DropDown
        FreqSlider      matlab.ui.control.Slider
        TimeZoomDrop    matlab.ui.control.DropDown
        MaxFreqDrop     matlab.ui.control.DropDown
        ExportBtn       matlab.ui.control.Button
        ResetButton     matlab.ui.control.Button

        NameEdit1       matlab.ui.control.EditField
        HTMLPicker1     matlab.ui.control.HTML
        RecBtn1         matlab.ui.control.Button
        PlayBtn1        matlab.ui.control.Button

        NameEdit2       matlab.ui.control.EditField
        HTMLPicker2     matlab.ui.control.HTML
        RecBtn2         matlab.ui.control.Button
        PlayBtn2        matlab.ui.control.Button

        SummaryLabel    matlab.ui.control.Label
        TabGroup        matlab.ui.container.TabGroup
        TabWaveFFT      matlab.ui.container.Tab
        TabHarmonics    matlab.ui.container.Tab
        TabSpectrogram  matlab.ui.container.Tab
        TabMetrics      matlab.ui.container.Tab

        AxTime1         matlab.ui.control.UIAxes
        AxTime2         matlab.ui.control.UIAxes
        AxFFT1          matlab.ui.control.UIAxes
        AxFFT2          matlab.ui.control.UIAxes
        AxBar           matlab.ui.control.UIAxes
        AxSpec1         matlab.ui.control.UIAxes
        AxSpec2         matlab.ui.control.UIAxes
        MetricsTable    matlab.ui.control.Table

        Sig1            double
        Sig2            double
        Fs1             double = 44100
        Fs2             double = 44100
    end

    methods (Access = private)

        function htmlFile = ensureUploaderHTML(~)
            appDir = fileparts(mfilename('fullpath'));
            if isempty(appDir), appDir = pwd; end
            htmlFile = fullfile(appDir, 'uploader.html');
            if ~isfile(htmlFile)
                fid = fopen(htmlFile, 'w');
                if fid == -1
                    htmlFile = fullfile(tempdir, 'uploader.html');
                    fid = fopen(htmlFile, 'w');
                end
                fprintf(fid, '%s\n', ...
                    '<!DOCTYPE html>', ...
                    '<html>', ...
                    '<body style="margin:0; font-family:Segoe UI,Arial,sans-serif; display:flex; align-items:center;">', ...
                    '  <input type="file" id="audioPicker" accept="audio/*,.wav,.mp3,.m4a,.flac,.ogg" style="font-size:11px; width:100%; cursor:pointer;" />', ...
                    '  <script>', ...
                    '    function setup(htmlComponent) {', ...
                    '      document.getElementById("audioPicker").addEventListener("change", async function(e) {', ...
                    '        const file = e.target.files[0];', ...
                    '        if (!file) return;', ...
                    '        try {', ...
                    '          const ctx = new (window.AudioContext || window.webkitAudioContext)();', ...
                    '          const buf = await ctx.decodeAudioData(await file.arrayBuffer());', ...
                    '          const ch = buf.getChannelData(0);', ...
                    '          const maxLen = Math.min(ch.length, Math.round(2.5 * buf.sampleRate));', ...
                    '          htmlComponent.Data = {', ...
                    '            status: "ok",', ...
                    '            name: file.name.replace(/\.[^/.]+$/, ""),', ...
                    '            fs: buf.sampleRate,', ...
                    '            samples: Array.from(ch.slice(0, maxLen))', ...
                    '          };', ...
                    '        } catch (err) {', ...
                    '          htmlComponent.Data = { status: "error", message: err.message };', ...
                    '        }', ...
                    '      });', ...
                    '    }', ...
                    '  </script>', ...
                    '</body>', ...
                    '</html>');
                fclose(fid);
            end
        end

        function noteStr = freqToNote(~, f0)
            if f0 <= 20
                noteStr = 'N/A';
                return;
            end
            notes = {'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'};
            midi = round(69 + 12 * log2(f0 / 440));
            noteIdx = mod(midi, 12) + 1;
            octave = floor(midi / 12) - 1;
            noteStr = sprintf('%s%d', notes{noteIdx}, octave);
        end

        function [f, P1, f0, harmMags, centroid, oddEvenRatio, effDur] = analyzeSignal(~, sig, fs)
            sig = sig(:);
            N = length(sig);
            win = 0.54 - 0.46 * cos(2 * pi * (0:N-1)' / max(1, N - 1));
            Y = fft(sig .* win);
            P2 = abs(Y / N);
            P1 = P2(1:floor(N/2)+1);
            P1(2:end-1) = 2 * P1(2:end-1);
            f = fs * (0:floor(N/2))' / N;

            validIdx = find(f >= 60 & f <= 2000);
            [~, relIdx] = max(P1(validIdx));
            f0 = f(validIdx(relIdx));

            magSum = sum(P1);
            if magSum > 0
                centroid = sum(f .* P1) / magSum;
            else
                centroid = 0;
            end

            harmMags = zeros(1, 5);
            tol = max(15, 0.04 * f0);
            for h = 1:5
                target = h * f0;
                band = find(abs(f - target) <= tol);
                if ~isempty(band)
                    harmMags(h) = max(P1(band));
                end
            end
            if harmMags(1) > 0
                harmMags = harmMags / harmMags(1);
            end

            oddSum = harmMags(1) + harmMags(3) + harmMags(5);
            evenSum = harmMags(2) + harmMags(4);
            if evenSum > 0.001
                oddEvenRatio = oddSum / evenSum;
            else
                oddEvenRatio = oddSum / 0.001;
            end

            env = abs(sig);
            activeSamples = sum(env > 0.15 * max(env));
            effDur = activeSamples / fs;
        end

        function plotSpectrogram(~, ax, sig, fs, titleStr, maxF)
            cla(ax);
            winLen = min(1024, floor(length(sig)/4));
            if winLen < 32
                return;
            end
            overlap = floor(0.75 * winLen);
            nfft = 2048;
            step = winLen - overlap;
            numFrames = floor((length(sig) - overlap) / step);
            if numFrames < 2
                return;
            end

            win = 0.54 - 0.46 * cos(2 * pi * (0:winLen-1)' / (winLen - 1));
            S = zeros(nfft/2 + 1, numFrames);
            for k = 1:numFrames
                idxStart = (k - 1) * step + 1;
                frame = sig(idxStart : idxStart + winLen - 1) .* win;
                F = abs(fft(frame, nfft));
                S(:, k) = 20 * log10(F(1:nfft/2 + 1) + 1e-6);
            end
            tVec = ((0:numFrames-1) * step + winLen/2) / fs;
            fVec = fs * (0:nfft/2) / nfft;
            fMask = fVec <= maxF;

            imagesc(ax, tVec, fVec(fMask), S(fMask, :));
            axis(ax, 'xy');
            colormap(ax, 'turbo');
            colorbar(ax);
            title(ax, [titleStr ' — Time-Frequency Spectrogram (dB)'], 'Interpreter', 'none');
            xlabel(ax, 'Time (s)');
            ylabel(ax, 'Frequency (Hz)');
        end

        function updatePlots(app)
            cBlue   = [0.10, 0.40, 1.00];
            cOrange = [0.90, 0.45, 0.00];

            if strcmp(app.ModeDropDown.Value, 'Simulated Baseline (Sustained vs. Decaying)')
                app.Fs1 = 44100;
                app.Fs2 = 44100;
                f0 = app.FreqSlider.Value;
                t = (0:1/app.Fs1:2.5)';

                app.Sig1 = 0.84*sin(2*pi*f0*t) + 0.06*sin(2*pi*2*f0*t);
                env = exp(-2.2*t);
                app.Sig2 = env .* (0.90*sin(2*pi*f0*t) + 0.75*sin(2*pi*2*f0*t) + ...
                                   0.60*sin(2*pi*3*f0*t) + 0.45*sin(2*pi*4*f0*t) + ...
                                   0.30*sin(2*pi*5*f0*t));

                if isempty(app.NameEdit1.Value)
                    app.NameEdit1.Value = 'Sustained Tone (Sim)';
                end
                if isempty(app.NameEdit2.Value)
                    app.NameEdit2.Value = 'Decaying Tone (Sim)';
                end
            end

            n1 = app.NameEdit1.Value;
            n2 = app.NameEdit2.Value;
            maxF = str2double(erase(app.MaxFreqDrop.Value, ' Hz'));
            zoomStr = app.TimeZoomDrop.Value;

            h1 = zeros(1, 5); h2 = zeros(1, 5);
            f0_1 = 0; f0_2 = 0; c1 = 0; c2 = 0; r1 = 0; r2 = 0; d1 = 0; d2 = 0;

            if ~isempty(app.Sig1)
                t1 = (0:length(app.Sig1)-1) / app.Fs1;
                plot(app.AxTime1, t1, app.Sig1, 'Color', cBlue, 'LineWidth', 1.1);
                if strcmp(zoomStr, 'Zoom 25 ms (Wave Shape)')
                    xlim(app.AxTime1, [min(0.10, max(t1)/2), min(0.125, max(t1))]);
                else
                    xlim(app.AxTime1, [0, max(t1)]);
                end
                title(app.AxTime1, [n1 ' | Time Domain'], 'Interpreter', 'none');
                xlabel(app.AxTime1, 'Time (s)');
                ylabel(app.AxTime1, 'Amplitude');
                grid(app.AxTime1, 'on');

                [f1, m1, f0_1, h1, c1, r1, d1] = app.analyzeSignal(app.Sig1, app.Fs1);
                plot(app.AxFFT1, f1, m1, 'Color', cBlue, 'LineWidth', 1.3);
                xlim(app.AxFFT1, [0, maxF]);
                title(app.AxFFT1, sprintf('%s | FFT (f0 = %.1f Hz, %s)', n1, f0_1, app.freqToNote(f0_1)), 'Interpreter', 'none');
                xlabel(app.AxFFT1, 'Frequency (Hz)');
                ylabel(app.AxFFT1, 'Magnitude');
                grid(app.AxFFT1, 'on');

                app.plotSpectrogram(app.AxSpec1, app.Sig1, app.Fs1, n1, maxF);
            end
if ~isempty(app.Sig2)
t2 = (0:length(app.Sig2)-1) / app.Fs2;
plot(app.AxTime2, t2, app.Sig2, 'Color', cOrange, 'LineWidth', 1.1);
if strcmp(zoomStr, 'Zoom 25 ms (Wave Shape)')
xlim(app.AxTime2, [min(0.10, max(t2)/2), min(0.125, max(t2))]);
else
xlim(app.AxTime2, [0, max(t2)]);
end
title(app.AxTime2, [n2 ' | Time Domain'], 'Interpreter', 'none');
xlabel(app.AxTime2, 'Time (s)');
ylabel(app.AxTime2, 'Amplitude');
grid(app.AxTime2, 'on');
[f2, m2, f0_2, h2, c2, r2, d2] = app.analyzeSignal(app.Sig2, app.Fs2);
plot(app.AxFFT2, f2, m2, 'Color', cOrange, 'LineWidth', 1.3);
xlim(app.AxFFT2, [0, maxF]);
title(app.AxFFT2, sprintf('%s | FFT (f0 = %.1f Hz, %s)', n2, f0_2, app.freqToNote(f0_2)), 'Interpreter', 'none');
xlabel(app.AxFFT2, 'Frequency (Hz)');
ylabel(app.AxFFT2, 'Magnitude');
grid(app.AxFFT2, 'on');
app.plotSpectrogram(app.AxSpec2, app.Sig2, app.Fs2, n2, maxF);
end
cla(app.AxBar);
b = bar(app.AxBar, 1:5, [h1; h2]', 'grouped');
b(1).FaceColor = cBlue;
b(2).FaceColor = cOrange;
xticklabels(app.AxBar, {'f0 (Fundamental)', '2f0 (2nd Harmonic)', '3f0 (3rd Harmonic)', '4f0 (4th Harmonic)', '5f0 (5th Harmonic)'});
ylabel(app.AxBar, 'Normalized Harmonic Strength (Relative to f0)');
ylim(app.AxBar, [0, 1.18]);
legend(app.AxBar, {n1, n2}, 'Interpreter', 'none', 'Location', 'northeast');
title(app.AxBar, 'Normalized Overtone Fingerprint Comparison (Timbre Signature)');
grid(app.AxBar, 'on');
for k = 1:2
xtips = b(k).XEndPoints;
ytips = b(k).YEndPoints;
labels = string(round(b(k).YData, 2));
text(app.AxBar, xtips, ytips, labels, 'HorizontalAlignment', 'center', ...
'VerticalAlignment', 'bottom', 'FontSize', 10, 'FontWeight', 'bold');
end
app.MetricsTable.ColumnName = {'Acoustic Feature / Timbre Parameter', n1, n2};
app.MetricsTable.Data = {
'Detected Fundamental Pitch f0 (Hz)', sprintf('%.2f Hz', f0_1), sprintf('%.2f Hz', f0_2);
'Nearest Musical Note', app.freqToNote(f0_1), app.freqToNote(f0_2);
'Spectral Centroid / Brightness (Hz)', sprintf('%.1f Hz', c1), sprintf('%.1f Hz', c2);
'2nd Harmonic Strength (2f0 / f0)', sprintf('%.2f', h1(2)), sprintf('%.2f', h2(2));
'3rd Harmonic Strength (3f0 / f0)', sprintf('%.2f', h1(3)), sprintf('%.2f', h2(3));
'4th Harmonic Strength (4f0 / f0)', sprintf('%.2f', h1(4)), sprintf('%.2f', h2(4));
'5th Harmonic Strength (5f0 / f0)', sprintf('%.2f', h1(5)), sprintf('%.2f', h2(5));
'Odd-to-Even Harmonic Ratio', sprintf('%.2f', r1), sprintf('%.2f', r2);
'Effective Sustain Duration (s)', sprintf('%.2f s', d1), sprintf('%.2f s', d2);
'Sampling Rate Fs (Hz)', sprintf('%d Hz', app.Fs1), sprintf('%d Hz', app.Fs2)
};
app.SummaryLabel.Text = sprintf('Detected Pitch — %s: %.1f Hz (%s)   |   %s: %.1f Hz (%s)', ...
n1, f0_1, app.freqToNote(f0_1), n2, f0_2, app.freqToNote(f0_2));
end
function processPickedData(app, src, idx)
d = src.Data;
if isempty(d) || ~isstruct(d)
return;
end
if isfield(d, 'status') && strcmp(d.status, 'error')
uialert(app.UIFigure, ['Could not decode audio: ' char(d.message)], 'Upload Error');
return;
end
raw = double(d.samples(:));
peak = max(abs(raw));
if peak == 0
uialert(app.UIFigure, 'The selected audio file is silent.', 'Audio Error');
return;
end
if idx == 1
app.Sig1 = raw / peak;
app.Fs1 = double(d.fs);
app.NameEdit1.Value = char(d.name);
else
app.Sig2 = raw / peak;
app.Fs2 = double(d.fs);
app.NameEdit2.Value = char(d.name);
end
app.ModeDropDown.Value = 'Custom / Recorded Audio';
app.updatePlots();
end
function recordFromMic(app, idx)
try
fs = 44100;
recObj = audiorecorder(fs, 16, 1);
dlg = uiprogressdlg(app.UIFigure, 'Title', 'Live Microphone Recording', ...
'Message', sprintf('Recording Instrument %d for 2.5 seconds... Play note now!', idx), ...
'Indeterminate', 'on');
recordblocking(recObj, 2.5);
close(dlg);
raw = getaudiodata(recObj);
peak = max(abs(raw));
if peak < 1e-4
uialert(app.UIFigure, 'No sound detected from microphone. Check mic permissions.', 'Mic Warning');
return;
end
if idx == 1
app.Sig1 = raw / peak;
app.Fs1 = fs;
app.NameEdit1.Value = 'Mic Recording 1';
else
app.Sig2 = raw / peak;
app.Fs2 = fs;
app.NameEdit2.Value = 'Mic Recording 2';
end
app.ModeDropDown.Value = 'Custom / Recorded Audio';
app.updatePlots();
catch ME
uialert(app.UIFigure, ['Microphone unavailable: ' ME.message], 'Mic Error');
end
end
function playAudio(app, idx)
try
clear sound;
if idx == 1 && ~isempty(app.Sig1)
sound(app.Sig1, app.Fs1);
elseif idx == 2 && ~isempty(app.Sig2)
sound(app.Sig2, app.Fs2);
end
catch ME
uialert(app.UIFigure, ['Audio playback unavailable: ' ME.message], 'Playback Info');
end
end
function exportReport(app, ~, ~)
[file, path] = uiputfile('Timbre_Analysis_Report.png', 'Save Current Analysis View');
if isequal(file, 0)
return;
end
exportapp(app.UIFigure, fullfile(path, file));
uialert(app.UIFigure, ['Saved screenshot to: ' fullfile(path, file)], 'Export Complete', 'Icon', 'success');
end
function resetToBaseline(app, ~, ~)
clear sound;
app.ModeDropDown.Value = 'Simulated Baseline (Sustained vs. Decaying)';
app.FreqSlider.Value = 440;
app.TimeZoomDrop.Value = 'Full Envelope (2.5 s)';
app.MaxFreqDrop.Value = '3000 Hz';
app.NameEdit1.Value = 'Sustained Tone (Sim)';
app.NameEdit2.Value = 'Decaying Tone (Sim)';
app.updatePlots();
end
end
methods (Access = public)
function app = SoundAnalyserApp
htmlFile = app.ensureUploaderHTML();
app.UIFigure = uifigure('Name', 'Musical Sound Analyser Using FFT | SJEC Group 8', ...
'Position', [80, 60, 1200, 740]);
% Row 1: Simulation, Zoom, Max Freq, Export, Reset
app.ModeDropDown = uidropdown(app.UIFigure, ...
'Items', {'Simulated Baseline (Sustained vs. Decaying)', 'Custom / Recorded Audio'}, ...
'Position', [20, 695, 270, 28], ...
'ValueChangedFcn', @(~,~) app.updatePlots());
uilabel(app.UIFigure, 'Text', 'Sim f0:', 'Position', [305, 698, 45, 22]);
app.FreqSlider = uislider(app.UIFigure, 'Limits', [220, 880], 'Value', 440, ...
'Position', [355, 708, 150, 3], ...
'ValueChangedFcn', @(~,~) app.updatePlots());
app.TimeZoomDrop = uidropdown(app.UIFigure, ...
'Items', {'Full Envelope (2.5 s)', 'Zoom 25 ms (Wave Shape)'}, ...
'Position', [530, 695, 190, 28], ...
'ValueChangedFcn', @(~,~) app.updatePlots());
app.MaxFreqDrop = uidropdown(app.UIFigure, ...
'Items', {'2000 Hz', '3000 Hz', '5000 Hz', '10000 Hz'}, ...
'Value', '3000 Hz', ...
'Position', [735, 695, 110, 28], ...
'ValueChangedFcn', @(~,~) app.updatePlots());
app.ExportBtn = uibutton(app.UIFigure, 'Text', 'Save PNG', ...
'Position', [865, 695, 100, 28], ...
'ButtonPushedFcn', @app.exportReport);
app.ResetButton = uibutton(app.UIFigure, 'Text', 'Reset / Stop', ...
'Position', [980, 695, 110, 28], ...
'ButtonPushedFcn', @app.resetToBaseline);
% Row 2: Instrument 1 & 2 Controls
uilabel(app.UIFigure, 'Text', 'Inst 1:', ...
'Position', [20, 652, 42, 22], 'FontWeight', 'bold', 'FontColor', [0.10, 0.40, 1.00]);
app.NameEdit1 = uieditfield(app.UIFigure, 'text', 'Value', 'Sustained Tone (Sim)', ...
'Position', [65, 650, 150, 26], ...
'ValueChangedFcn', @(~,~) app.updatePlots());
app.HTMLPicker1 = uihtml(app.UIFigure, 'HTMLSource', htmlFile, ...
'Position', [225, 647, 195, 30], ...
'DataChangedFcn', @(src,~) app.processPickedData(src, 1));
app.RecBtn1 = uibutton(app.UIFigure, 'Text', 'Mic 1', ...
'Position', [425, 650, 60, 26], ...
'ButtonPushedFcn', @(~,~) app.recordFromMic(1));
app.PlayBtn1 = uibutton(app.UIFigure, 'Text', 'Play 1', ...
'Position', [490, 650, 65, 26], ...
'ButtonPushedFcn', @(~,~) app.playAudio(1));
uilabel(app.UIFigure, 'Text', 'Inst 2:', ...
'Position', [600, 652, 42, 22], 'FontWeight', 'bold', 'FontColor', [0.90, 0.45, 0.00]);
app.NameEdit2 = uieditfield(app.UIFigure, 'text', 'Value', 'Decaying Tone (Sim)', ...
'Position', [645, 650, 150, 26], ...
'ValueChangedFcn', @(~,~) app.updatePlots());
app.HTMLPicker2 = uihtml(app.UIFigure, 'HTMLSource', htmlFile, ...
'Position', [805, 647, 195, 30], ...
'DataChangedFcn', @(src,~) app.processPickedData(src, 2));
app.RecBtn2 = uibutton(app.UIFigure, 'Text', 'Mic 2', ...
'Position', [1005, 650, 60, 26], ...
'ButtonPushedFcn', @(~,~) app.recordFromMic(2));
app.PlayBtn2 = uibutton(app.UIFigure, 'Text', 'Play 2', ...
'Position', [1070, 650, 65, 26], ...
'ButtonPushedFcn', @(~,~) app.playAudio(2));
% Live Pitch Banner
app.SummaryLabel = uilabel(app.UIFigure, 'Text', '', ...
'Position', [20, 618, 1140, 22], ...
'FontWeight', 'bold', 'FontColor', [0.06, 0.14, 0.24]);
% 4 Analysis Tabs
app.TabGroup = uitabgroup(app.UIFigure, 'Position', [20, 15, 1160, 595]);
app.TabWaveFFT = uitab(app.TabGroup, 'Title', '1. Time & FFT Spectrum (4-Panel)');
app.TabHarmonics = uitab(app.TabGroup, 'Title', '2. Grouped Harmonic Bars (f0 - 5f0)');
app.TabSpectrogram = uitab(app.TabGroup, 'Title', '3. Time-Frequency Spectrograms');
app.TabMetrics = uitab(app.TabGroup, 'Title', '4. Acoustic Timbre Metrics Table');
app.AxTime1 = uiaxes(app.TabWaveFFT, 'Position', [15, 290, 550, 265]);
app.AxTime2 = uiaxes(app.TabWaveFFT, 'Position', [590, 290, 550, 265]);
app.AxFFT1  = uiaxes(app.TabWaveFFT, 'Position', [15, 10, 550, 265]);
app.AxFFT2  = uiaxes(app.TabWaveFFT, 'Position', [590, 10, 550, 265]);
app.AxBar   = uiaxes(app.TabHarmonics, 'Position', [30, 25, 1100, 520]);
app.AxSpec1 = uiaxes(app.TabSpectrogram, 'Position', [15, 25, 550, 520]);
app.AxSpec2 = uiaxes(app.TabSpectrogram, 'Position', [590, 25, 550, 520]);
app.MetricsTable = uitable(app.TabMetrics, 'Position', [25, 25, 1110, 520], 'FontSize', 13);
app.updatePlots();
end
end
end