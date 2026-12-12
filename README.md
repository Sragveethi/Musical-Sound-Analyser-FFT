# Musical-Sound-Analyser-FFT
•  Interactive MATLAB App Designer workstation for musical timbre &amp; harmonic spectrum analysis using Fast Fourier Transform (FFT), spectrograms, and Web Audio file upload.
# Musical Sound Analyser Using FFT

An interactive **MATLAB App Designer** application that visualizes and compares why different musical instruments sound distinct even when playing the exact same musical note.

[![Open in MATLAB Online](https://mathworks.com)](https://mathworks.com)

---

## Key Features
* **Direct Local Audio Upload (MATLAB Online & Desktop):** Built-in HTML5 Web Audio bridge lets you pick `.wav`, `.mp3`, `.m4a`, `.flac`, or `.ogg` files directly from your computer's **Downloads** folder.
* **Live Microphone Capture & Playback:** Record 2.5-second live instrument or vocal samples (`Mic 1` / `Mic 2`) and play them back in-app (`Play 1` / `Play 2`).
* **Automatic Pitch & Musical Note Detection:** Applies a Hamming window and single-sided FFT to identify the fundamental frequency ($f_0$) and nearest musical note (e.g., `440.0 Hz / A4`).
* **4-Tab Acoustic Analysis Dashboard:**
  1. **Time & FFT Spectrum (4-Panel):** Side-by-side time-domain waveforms (with `25 ms` cycle zoom) and FFT magnitude spectra.
  2. **Grouped Harmonic Bars ($f_0$ – $5f_0$):** Normalized overtone fingerprint comparing harmonic strengths.
  3. **Time-Frequency Spectrograms:** Short-Time Fourier Transform (STFT) heatmaps showing overtone sustain and decay over time.
  4. **Acoustic Timbre Metrics Table:** Quantitative comparison of **Spectral Centroid (Brightness)**, **Odd-to-Even Harmonic Ratio**, and **Effective Sustain Duration**.
* **One-Click Report Export:** Save high-resolution PNG figures (`Save PNG`) directly for lab reports and presentations.

---

## How to Run
1. Click the **Open in MATLAB Online** badge above (or clone this repository).
2. In the MATLAB Command Window, run:
   ```matlab
   SoundAnalyserApp
   ```
*(Note: `uploader.html` is generated automatically when the app launches—no extra setup files required.)*

---

## Project Details
* **Course:** Signals and Systems (Problem-Based Learning)
* **Institution:** St Joseph Engineering College (SJEC), Mangaluru — Group 8
