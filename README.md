Musical-Sound-Analyser-FFT

Interactive MATLAB App Designer workstation for musical timbre &amp; harmonic spectrum analysis using Fast Fourier Transform (FFT), spectrograms, and Web Audio file upload.

[![Open in MATLAB Online](https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg)](https://matlab.mathworks.com/open/github/v1?repo=Sragveethi/Musical-Sound-Analyser-FFT&file=SoundAnalyserApp.m)


Key Features:
Direct Local Audio Upload (MATLAB Online & Desktop):Built-in HTML5 Web Audio bridge lets you pick files directly from your computer's Downloads folder.

Live Microphone Capture & Playback:Record 2.5-second live instrument or vocal samples (`Mic 1` / `Mic 2`) and play them back in-app (`Play 1` / `Play 2`).

Automatic Pitch & Musical Note Detection:Applies a Hamming window and single-sided FFT to identify the fundamental frequency and nearest musical note.
 
 Acoustic Analysis Dashboard:
  1. Time & FFT Spectrum: Side-by-side time-domain waveforms and FFT magnitude spectra.
  2. Grouped Harmonic Bars: Normalized overtone fingerprint comparing harmonic strengths.
  3. Time-Frequency Spectrograms: Short-Time Fourier Transform (STFT) heatmaps showing overtone sustain and decay over time.
  4. Acoustic Timbre Metrics Table: Quantitative comparison of Spectral Centroid (Brightness), Odd-to-Even Harmonic Ratio and Effective Sustain Duration.
One-Click Report Export: Save high-resolution PNG figures (`Save PNG`) directly for lab reports and presentations.

How to Run:
1. Click the **Open in MATLAB Online** badge above (or clone this repository).
2. In the MATLAB Command Window, run:
   matlab-SoundAnalyserApp
 
