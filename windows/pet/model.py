from __future__ import annotations

import math
import random
import time
from dataclasses import dataclass, field

from .engine import BandEngine
from .melody import ALL_MELODIES, Melody, PianoKeys


ROLE_SIZE = {
    "drummer": (112.0, 122.0),
    "guitarist": (124.0, 120.0),
    "keyboardist": (128.0, 118.0),
    "singer": (108.0, 130.0),
}
ROLES = ("drummer", "guitarist", "keyboardist", "singer")


@dataclass
class BandActor:
    role: str
    x: float
    y: float
    target_x: float
    target_y: float
    facing: float
    anim: float
    next_wander_at: float
    home_x: float
    home_y: float


@dataclass
class MusicParticle:
    x: float
    y: float
    born: float
    life: float
    glyph: str
    drift: float
    color: tuple[float, float, float]


@dataclass
class PetModel:
    is_soloing: bool = False
    melody_index: int = 0
    now: float = 0.0
    blink: float = 0.0
    pressed_visual: set[int] = field(default_factory=set)
    particles: list[MusicParticle] = field(default_factory=list)
    left_hand_target: float = 0.30
    right_hand_target: float = 0.70
    left_hand_dip: float = 0.0
    right_hand_dip: float = 0.0
    mouth_open: bool = False
    stage_w: float = 1280.0
    stage_h: float = 800.0
    actors: list[BandActor] = field(default_factory=list)
    solo_role: str | None = None
    solo_phase: str = "wandering"
    hovered_role: str | None = None
    ensemble: bool = False
    band: BandEngine = field(default_factory=BandEngine)

    _clock_start: float = field(default_factory=time.perf_counter)
    _loop_start: float = 0.0
    _fired: set[int] = field(default_factory=set)
    _next_blink_at: float = 2.0
    _blink_until: float = 0.0
    _idle_beat_at: float = 0.2
    _idle_step: int = 0
    _solo_beat: int = 0
    _next_solo_beat_at: float = 0.0
    _groove_end: float = 0.0
    _mouth_until: float = 0.0
    _last_tick: float = field(default_factory=time.perf_counter)

    @property
    def melody(self) -> Melody:
        return ALL_MELODIES[self.melody_index % len(ALL_MELODIES)]

    def start(self) -> None:
        self.band.set_muted(True)
        self._clock_start = time.perf_counter()
        self._last_tick = self._clock_start

    def set_stage(self, width: float, height: float) -> None:
        first = not self.actors
        self.stage_w = width
        self.stage_h = height
        if first:
            self._spawn_actors()
        else:
            self._clamp_actors()

    def actor(self, role: str) -> BandActor | None:
        return next((item for item in self.actors if item.role == role), None)

    def role_at(self, x: float, y: float) -> str | None:
        for actor in reversed(self.actors):
            width, height = ROLE_SIZE[actor.role]
            left = actor.x - width / 2 - 4
            top = actor.y - height / 2 - 4
            if left <= x <= left + width + 8 and top <= y <= top + height + 8:
                return actor.role
        return None

    def start_solo(self, role: str | None = None) -> None:
        chosen = role or self.hovered_role or self.solo_role or "keyboardist"
        if self.is_soloing and not self.ensemble and self.solo_role == chosen and self.solo_phase == "performing":
            self.melody_index = (self.melody_index + 1) % len(ALL_MELODIES)
        self.ensemble = False
        for actor in self.actors:
            if actor.role == chosen:
                actor.home_x = actor.x
                actor.home_y = actor.y
        self.solo_role = chosen
        self.solo_phase = "running"
        self.is_soloing = True
        self.band.set_muted(True)
        self._fired.clear()
        self.pressed_visual.clear()
        self.particles.clear()
        self._mouth_until = 0

    @property
    def can_call_band(self) -> bool:
        if not self.hovered_role or not self.solo_role:
            return False
        return (
            self.is_soloing
            and not self.ensemble
            and self.hovered_role == self.solo_role
            and self.solo_phase in ("running", "performing")
        )

    def call_band_together(self) -> None:
        if not (self.can_call_band or (self.is_soloing and not self.ensemble and self.solo_role is not None)):
            return
        for actor in self.actors:
            if actor.role != self.solo_role:
                actor.home_x = actor.x
                actor.home_y = actor.y
        self.ensemble = True
        self.solo_phase = "running"
        self.is_soloing = True
        self.band.set_muted(True)
        self._mouth_until = 0
        self.particles.clear()

    def is_stage_bound(self, role: str) -> bool:
        if not self.is_soloing:
            return False
        if self.ensemble:
            return self.solo_phase != "wandering"
        return self.solo_role == role and self.solo_phase != "wandering"

    def is_performing(self, role: str) -> bool:
        return self.is_soloing and self.solo_phase == "performing" and (self.ensemble or self.solo_role == role)

    def stage_rect(self) -> tuple[float, float, float, float]:
        width = 560.0
        height = 168.0
        return (self.stage_w - width - 14, self.stage_h - height - 10, width, height)

    def stage_spot(self, role: str) -> tuple[float, float]:
        x, y, width, _height = self.stage_rect()
        slot = {"drummer": 0.15, "guitarist": 0.38, "singer": 0.60, "keyboardist": 0.84}[role]
        return (x + width * slot, y + 62)

    def tick(self) -> None:
        media = time.perf_counter()
        dt = min(0.05, media - self._last_tick)
        self._last_tick = media
        self.now = media - self._clock_start
        self._update_blink()
        self.particles = [p for p in self.particles if self.now - p.born <= p.life]
        self._decay_motion()
        self.mouth_open = self.now < self._mouth_until
        self._update_actors(dt)
        if self.solo_phase == "performing":
            self._play_solo()
        elif self.solo_phase == "wandering":
            self._play_silent_groove()

    def _spawn_actors(self) -> None:
        slots = max(1, len(ROLES) - 1)
        self.actors = []
        for index, role in enumerate(ROLES):
            x = self.stage_w * (0.14 + index * (0.72 / slots))
            y = self.stage_h * (0.62 + (index % 2) * 0.12)
            self.actors.append(
                BandActor(role, x, y, x, y, -1 if index == 1 else 1, index * 0.7, 0.4 + index * 0.5, x, y)
            )
        for index in range(len(self.actors)):
            self._pick_target(index)

    def _update_actors(self, dt: float) -> None:
        for index, actor in enumerate(self.actors):
            speed = 2.0 if self.is_performing(actor.role) else 1.0
            actor.anim += dt * speed
            if self.is_stage_bound(actor.role):
                if self.solo_phase == "running":
                    self._move(index, self.stage_spot(actor.role), 280, dt)
                elif self.solo_phase == "performing":
                    spot = self.stage_spot(actor.role)
                    actor.x, actor.y = spot
                    actor.facing = 1
                elif self.solo_phase == "returning":
                    self._move(index, (actor.home_x, actor.home_y), 160, dt)
                else:
                    self._wander(index, dt)
            else:
                self._wander(index, dt)

        if self.solo_phase == "running" and self._stage_crew_arrived():
            self._begin_performance()
        if self.solo_phase == "returning" and self._stage_crew_home():
            self.solo_phase = "wandering"
            self.solo_role = None
            self.ensemble = False
            self.is_soloing = False
            for actor in self.actors:
                actor.next_wander_at = self.now + 0.4

    def _stage_crew_arrived(self) -> bool:
        for actor in self.actors:
            if not self.is_stage_bound(actor.role):
                continue
            spot = self.stage_spot(actor.role)
            if math.hypot(actor.x - spot[0], actor.y - spot[1]) >= 3:
                return False
        return True

    def _stage_crew_home(self) -> bool:
        for actor in self.actors:
            if not self.is_stage_bound(actor.role):
                continue
            if math.hypot(actor.x - actor.home_x, actor.y - actor.home_y) >= 3:
                return False
        return True

    def _wander(self, index: int, dt: float) -> None:
        actor = self.actors[index]
        if self.now >= actor.next_wander_at:
            self._pick_target(index)
        target = (actor.target_x, actor.target_y)
        self._move(index, target, 34, dt)
        if math.hypot(target[0] - actor.x, target[1] - actor.y) < 4:
            actor.next_wander_at = self.now + random.uniform(1.6, 3.4)

    def _pick_target(self, index: int) -> None:
        actor = self.actors[index]
        width, height = ROLE_SIZE[actor.role]
        margin_x = width / 2 + 8
        margin_y = height / 2 + 8
        actor.target_x = random.uniform(margin_x, max(margin_x + 1, self.stage_w - margin_x))
        actor.target_y = random.uniform(margin_y, max(margin_y + 1, self.stage_h - margin_y))
        actor.next_wander_at = self.now + random.uniform(2.0, 4.2)

    def _move(self, index: int, target: tuple[float, float], speed: float, dt: float) -> None:
        actor = self.actors[index]
        dx = target[0] - actor.x
        dy = target[1] - actor.y
        dist = max(0.001, math.hypot(dx, dy))
        step = min(dist, speed * dt)
        actor.x += dx / dist * step
        actor.y += dy / dist * step
        if abs(dx) > 1.5:
            actor.facing = 1 if dx >= 0 else -1

    def _begin_performance(self) -> None:
        self.solo_phase = "performing"
        self.band.set_muted(False)
        self.band.start()
        self._loop_start = self.now
        self._fired.clear()
        self._solo_beat = 0
        self._next_solo_beat_at = self.now
        self._groove_end = self.now + 7.2
        self._idle_step = 0

    def _play_solo(self) -> None:
        if self.ensemble:
            self._play_ensemble()
            return
        role = self.solo_role
        if role == "keyboardist":
            self._play_keyboard_solo()
        elif role == "singer":
            self._play_singer_solo()
        elif role in ("drummer", "guitarist"):
            self._play_groove_solo(role)

    def _play_ensemble(self) -> None:
        melody = self.melody
        t = self.now - self._loop_start
        if t >= melody.length:
            self._mouth_until = 0
            self._finish_performance()
            return
        for index, note in enumerate(melody.notes):
            if t >= note.start and index not in self._fired:
                self._fired.add(index)
                self.band.play("piano", note.midi, note.duration)
                self.band.play("vocal", note.midi, note.duration)
                self._strike_keys(PianoKeys.white_index(note.midi) % 8, note.midi)
                self._mouth_until = self.now + min(0.32, max(0.16, note.duration))
                self._spawn_note()
                self._spawn_singer_note()
        while self.now >= self._next_solo_beat_at:
            self._play_drum_beat(self._solo_beat, True)
            self._play_guitar_beat(self._solo_beat, True)
            self._solo_beat += 1
            self._next_solo_beat_at += 0.22

    def _play_keyboard_solo(self) -> None:
        melody = self.melody
        t = self.now - self._loop_start
        if t >= melody.length:
            self._finish_performance()
            return
        for index, note in enumerate(melody.notes):
            if t >= note.start and index not in self._fired:
                self._fired.add(index)
                self.band.play("piano", note.midi, note.duration)
                self._strike_keys(PianoKeys.white_index(note.midi) % 8, note.midi)
                self._spawn_note()

    def _play_singer_solo(self) -> None:
        melody = self.melody
        t = self.now - self._loop_start
        if t >= melody.length:
            self._mouth_until = 0
            self._finish_performance()
            return
        for index, note in enumerate(melody.notes):
            if t >= note.start and index not in self._fired:
                self._fired.add(index)
                self.band.play("vocal", note.midi, note.duration)
                self._mouth_until = self.now + min(0.32, max(0.16, note.duration))
                self._spawn_singer_note()

    def _play_groove_solo(self, role: str) -> None:
        if self.now >= self._groove_end:
            self._finish_performance()
            return
        while self.now >= self._next_solo_beat_at:
            if role == "drummer":
                self._play_drum_beat(self._solo_beat, True)
            else:
                self._play_guitar_beat(self._solo_beat, True)
            self._solo_beat += 1
            self._next_solo_beat_at += 0.22

    def _play_silent_groove(self) -> None:
        if self.now < self._idle_beat_at:
            return
        self._idle_beat_at = self.now + 0.28
        self._idle_step += 1
        white = random.randrange(8)
        self._strike_keys(white, 60 if white < 4 else 72)

    def _play_drum_beat(self, step: int, audible: bool) -> None:
        eighth = step % 8
        if audible:
            self.band.play("hat")
        if eighth in (0, 4) and audible:
            self.band.play("kick")
        if eighth in (2, 6) and audible:
            self.band.play("snare")
            self.band.play("hat")

    def _play_guitar_beat(self, step: int, audible: bool) -> None:
        if not audible:
            return
        eighth = step % 8
        if eighth in (0, 3, 6):
            root = self._guitar_root(self.melody, self.now - self._loop_start)
            self.band.play("guitar", root, 0.28)
            self.band.play("guitar", root + 7, 0.24)
            if eighth == 0:
                self.band.play("guitar", root + 12, 0.2)

    @staticmethod
    def _guitar_root(melody: Melody, when: float) -> int:
        nearby = None
        for note in melody.notes:
            if note.start <= when + 0.05:
                nearby = note
        if nearby is None and melody.notes:
            nearby = melody.notes[0]
        midi = (nearby.midi if nearby else 60) - 12
        return min(max(midi, 48), 64)

    def _finish_performance(self) -> None:
        self.band.set_muted(True)
        self.pressed_visual.clear()
        self.particles.clear()
        self._mouth_until = 0
        self.mouth_open = False
        self.solo_phase = "returning"
        self.melody_index = (self.melody_index + 1) % len(ALL_MELODIES)

    def _strike_keys(self, white_index: int, midi_hint: int) -> None:
        self.pressed_visual = {white_index}
        x = (white_index + 0.5) / 8.0
        if midi_hint < 67:
            self.left_hand_target = x
            self.left_hand_dip = 1
        else:
            self.right_hand_target = x
            self.right_hand_dip = 1

    def _spawn_singer_note(self) -> None:
        actor = self.actor("singer")
        if actor is None:
            return
        self.particles.append(
            MusicParticle(actor.x + 18, actor.y - 28, self.now, 1.05, random.choice(("♪", "♫")), random.uniform(-8, 12), (0.95, 0.55, 0.72))
        )
        if len(self.particles) > 12:
            self.particles = self.particles[-12:]

    def _spawn_note(self) -> None:
        actor = self.actor("keyboardist")
        if actor is None:
            return
        colors = ((0.45, 0.82, 0.42), (0.95, 0.55, 0.72))
        self.particles.append(
            MusicParticle(
                actor.x + 28,
                actor.y - 18,
                self.now,
                1.1,
                random.choice(("♪", "♫", "♩")),
                random.uniform(-10, 10),
                random.choice(colors),
            )
        )
        if len(self.particles) > 12:
            self.particles = self.particles[-12:]

    def _decay_motion(self) -> None:
        self.left_hand_dip *= 0.78
        self.right_hand_dip *= 0.78
        if self.left_hand_dip < 0.15 and self.right_hand_dip < 0.15:
            self.pressed_visual.clear()

    def _update_blink(self) -> None:
        if self.now >= self._next_blink_at:
            self._blink_until = self.now + 0.12
            self._next_blink_at = self.now + random.uniform(2.2, 4.0)
        if self.now < self._blink_until:
            p = 1 - abs((self._blink_until - self.now) / 0.06 - 1)
            self.blink = max(0.0, min(1.0, p))
        else:
            self.blink = 0.0

    def _clamp_actors(self) -> None:
        for actor in self.actors:
            width, height = ROLE_SIZE[actor.role]
            actor.x = min(max(actor.x, width / 2), self.stage_w - width / 2)
            actor.y = min(max(actor.y, height / 2), self.stage_h - height / 2)
