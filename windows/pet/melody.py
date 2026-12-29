from __future__ import annotations

from dataclasses import dataclass


@dataclass(frozen=True)
class NoteEvent:
    midi: int
    start: float
    duration: float


@dataclass(frozen=True)
class Melody:
    name: str
    bpm: float
    notes: tuple[NoteEvent, ...]
    length: float


def _sequence(bpm: float, steps: list[tuple[int, float]]) -> tuple[NoteEvent, ...]:
    beat = 60.0 / bpm
    t = 0.15
    notes: list[NoteEvent] = []
    for midi, beats in steps:
        duration = beats * beat * 0.86
        notes.append(NoteEvent(midi=midi, start=t, duration=duration))
        t += beats * beat
    return tuple(notes)


def _normalized(name: str, bpm: float, notes: tuple[NoteEvent, ...]) -> Melody:
    end = max((note.start + note.duration for note in notes), default=0.0)
    return Melody(name=name, bpm=bpm, notes=notes, length=end + 0.45)


AFTERNOON_PRACTICE = _normalized(
    "午后练习",
    108,
    _sequence(
        108,
        [
            (60, 1), (64, 1), (67, 1), (64, 1),
            (65, 1), (69, 1), (67, 2),
            (64, 1), (67, 1), (71, 1), (67, 1),
            (69, 1), (67, 1), (64, 2),
            (60, 1), (62, 1), (64, 1), (67, 1),
            (69, 1), (67, 1), (64, 1), (62, 1),
            (60, 2), (64, 1), (67, 1),
            (72, 2), (67, 1), (64, 1),
            (60, 4),
        ],
    ),
)

WINDOW_WALTZ = _normalized(
    "窗边圆舞",
    132,
    _sequence(
        132,
        [
            (67, 1), (64, 1), (60, 1),
            (65, 1), (62, 1), (59, 1),
            (64, 1), (67, 1), (72, 1),
            (71, 1), (67, 1), (64, 1),
            (65, 1), (69, 1), (72, 1),
            (71, 1), (69, 1), (67, 1),
            (64, 1), (62, 1), (60, 1),
            (62, 1), (64, 1), (67, 1),
            (72, 2), (67, 1),
            (64, 3),
        ],
    ),
)

DING_DONG = _normalized(
    "叮叮咚咚",
    120,
    _sequence(
        120,
        [
            (72, 0.5), (72, 0.5), (67, 1),
            (69, 0.5), (69, 0.5), (64, 1),
            (65, 0.5), (67, 0.5), (69, 0.5), (71, 0.5),
            (72, 2),
            (71, 0.5), (69, 0.5), (67, 0.5), (65, 0.5),
            (64, 1), (67, 1),
            (60, 0.5), (64, 0.5), (67, 0.5), (72, 0.5),
            (76, 2),
            (72, 1), (67, 1),
            (64, 1), (60, 1),
            (60, 2),
        ],
    ),
)

ALL_MELODIES = (AFTERNOON_PRACTICE, WINDOW_WALTZ, DING_DONG)


class PianoKeys:
    MIN_MIDI = 60
    MAX_MIDI = 76

    @staticmethod
    def is_black(midi: int) -> bool:
        return midi % 12 in (1, 3, 6, 8, 10)

    @classmethod
    def clamped(cls, midi: int) -> int:
        return min(max(midi, cls.MIN_MIDI), cls.MAX_MIDI)

    @classmethod
    def white_index(cls, midi: int) -> int:
        clamped = cls.clamped(midi)
        index = 0
        for note in range(cls.MIN_MIDI, clamped):
            if not cls.is_black(note):
                index += 1
        if cls.is_black(clamped):
            return max(0, index - 1)
        return index
