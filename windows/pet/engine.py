from __future__ import annotations

import threading

import numpy as np

try:
    import sounddevice as sd
except Exception:  # pragma: no cover - audio device may be missing
    sd = None


class BandEngine:
    def __init__(self) -> None:
        self._lock = threading.Lock()
        self._clips: list[tuple[np.ndarray, int]] = []
        self._sample_rate = 44100.0
        self._muted = True
        self._started = False
        self._rng = np.random.default_rng(0xA341316C)
        self._stream = None

    def start(self) -> None:
        if self._started or sd is None:
            return
        try:
            device = sd.query_devices(kind="output")
            rate = float(device.get("default_samplerate") or 44100)
            self._sample_rate = rate if rate > 0 else 44100.0
            self._stream = sd.OutputStream(
                samplerate=self._sample_rate,
                channels=1,
                dtype="float32",
                callback=self._callback,
                blocksize=512,
            )
            self._stream.start()
            self._started = True
        except Exception:
            self._stream = None
            self._started = False

    def set_muted(self, muted: bool) -> None:
        with self._lock:
            self._muted = muted
            if muted:
                self._clips.clear()

    def play(self, kind: str, midi: int | None = None, duration: float = 0.3) -> None:
        with self._lock:
            muted = self._muted
            rate = self._sample_rate
        if muted:
            return
        self.start()
        clip = self._render_clip(kind, midi, duration, rate)
        with self._lock:
            if self._muted:
                return
            if len(self._clips) >= 16:
                self._clips.pop(0)
            self._clips.append((clip, 0))

    def _callback(self, outdata, frames, _time, _status) -> None:
        mix = np.zeros(frames, dtype=np.float32)
        with self._lock:
            muted = self._muted
            kept: list[tuple[np.ndarray, int]] = []
            if not muted:
                for samples, pos in self._clips:
                    end = min(len(samples), pos + frames)
                    chunk = samples[pos:end]
                    mix[: len(chunk)] += chunk
                    if end < len(samples):
                        kept.append((samples, end))
            self._clips = kept
        if muted:
            outdata.fill(0)
            return
        np.tanh(mix * 0.85, out=mix)
        mix *= 0.62
        outdata[:, 0] = mix

    def _render_clip(self, kind: str, midi: int | None, duration: float, rate: float) -> np.ndarray:
        if kind == "piano":
            freq, dur = self._freq(midi or 60), max(0.12, duration)
        elif kind == "bass":
            freq, dur = self._freq(midi or 48), max(0.16, duration)
        elif kind == "guitar":
            freq, dur = self._freq(midi or 60), max(0.12, duration)
        elif kind == "vocal":
            freq, dur = self._freq(midi or 60), max(0.14, duration)
        elif kind == "kick":
            freq, dur = 92.0, 0.18
        elif kind == "snare":
            freq, dur = 180.0, 0.14
        else:
            kind, freq, dur = "hat", 800.0, 0.05

        count = int((dur + 0.45) * rate) + 1
        t = np.arange(count, dtype=np.float64) / rate
        phase = t
        released = t >= dur
        two_pi = 2.0 * np.pi

        if kind == "piano":
            env = np.minimum(1.0, t / 0.008) * np.exp(-t * 2.1) * np.where(released, np.exp(-(t - dur) * 8), 1.0)
            wave = self._tone(freq, phase, 1.0) * 0.34 * env
            extra = 0.92 ** np.arange(count)
            wave += self._noise(count) * extra * 0.08
        elif kind == "bass":
            env = np.minimum(1.0, t / 0.01) * np.exp(-t * 1.6) * np.where(released, np.exp(-(t - dur) * 7), 1.0)
            wave = (np.sin(two_pi * freq * phase) + 0.35 * np.sin(two_pi * freq * 2 * phase)) * 0.42 * env
        elif kind == "guitar":
            env = np.minimum(1.0, t / 0.004) * np.exp(-t * 3.4) * np.where(released, np.exp(-(t - dur) * 9), 1.0)
            wave = self._tone(freq, phase, 1.25) * 0.22 * env
            extra = 0.88 ** np.arange(count)
            wave += self._noise(count) * extra * 0.06
        elif kind == "vocal":
            env = np.minimum(1.0, t / 0.03) * np.exp(-t * 1.1) * np.where(released, np.exp(-(t - dur) * 6), 1.0)
            vib = 1.0 + 0.012 * np.sin(two_pi * 5.5 * t)
            wave = np.sin(two_pi * freq * vib * phase) * 0.20 * env
            wave += np.sin(two_pi * freq * 2 * phase) * 0.04 * env
        elif kind == "kick":
            env = np.exp(-t * 14)
            sweep = 92.0 * np.exp(-t * 8)
            wave = np.sin(two_pi * sweep * phase) * 0.70 * env
        elif kind == "snare":
            env = np.exp(-t * 18)
            wave = (self._noise(count) * 0.55 + np.sin(two_pi * 180 * phase) * 0.25) * env
        else:
            env = np.exp(-t * 42)
            wave = self._noise(count) * 0.22 * env
        return wave.astype(np.float32)

    @staticmethod
    def _tone(freq: float, phase: np.ndarray, bright: float) -> np.ndarray:
        two_pi = 2.0 * np.pi
        return (
            np.sin(two_pi * freq * phase)
            + 0.40 * bright * np.sin(two_pi * freq * 2 * phase)
            + 0.22 * bright * np.sin(two_pi * freq * 3 * phase)
            + 0.12 * np.sin(two_pi * freq * 4 * phase)
        )

    @staticmethod
    def _freq(midi: int) -> float:
        return 440.0 * (2.0 ** ((midi - 69) / 12.0))

    def _noise(self, count: int) -> np.ndarray:
        # Same rough range as the Mac synth noise, generated fast enough for live playback.
        return self._rng.uniform(-1.0, 1.0, count)
