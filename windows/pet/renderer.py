from __future__ import annotations

import math

from PySide6.QtCore import QPointF, QRectF, Qt
from PySide6.QtGui import QColor, QFont, QPainter, QPainterPath, QPen, QTransform

from .model import ROLE_SIZE, PetModel


def C(r: float, g: float, b: float, a: float = 1.0) -> QColor:
    return QColor.fromRgbF(r, g, b, a)


INK = C(0, 0, 0)
WHITE = C(1, 1, 1)
PINK = C(0.96, 0.50, 0.64)
GUITAR_YELLOW = C(0.98, 0.82, 0.22)
CAP_BLUE = C(0.28, 0.46, 0.78)
HEADBAND = C(0.90, 0.28, 0.32)
CYMBAL = C(0.96, 0.90, 0.30)
BEER = C(0.96, 0.74, 0.18)
FOAM = C(0.98, 0.96, 0.90)
HEADSTOCK = C(0.58, 0.84, 0.28)
SPARK = C(0.99, 0.84, 0.16)
NOTE_GREEN = C(0.40, 0.76, 0.26)
NOTE_PINK = C(0.95, 0.40, 0.60)
STICK = C(0.42, 0.70, 0.20)
SHIRT_BLUE = C(0.55, 0.74, 0.92)
SHIRT_GREEN = C(0.62, 0.82, 0.52)
SHIRT_YELLOW = C(0.98, 0.86, 0.42)
PANTS = C(0.35, 0.38, 0.48)
WOOD = C(0.72, 0.48, 0.28)
WOOD_DARK = C(0.55, 0.34, 0.18)
SPEAKER = C(0.22, 0.22, 0.24)
LAMP_ON = C(0.99, 0.86, 0.28)
LAMP_OFF = C(0.75, 0.75, 0.72)
HOUSING = C(0.25, 0.25, 0.28)
BULB = C(1.0, 0.94, 0.55)
BEAM = C(1.0, 0.93, 0.45, 0.28)
CORE = C(1.0, 0.97, 0.72, 0.22)
POOL = C(1.0, 0.92, 0.40, 0.34)
MIC = C(0.25, 0.25, 0.28)
MIC_HEAD = C(0.72, 0.74, 0.78)
BACK_GUITAR = C(0.42, 0.60, 0.90)
SINGER_PANTS = C(0.90, 0.90, 0.92)
STRIPE_PALETTES = (
    (C(0.93, 0.27, 0.36), C(0.27, 0.36, 0.92), C(0.88, 0.27, 0.76)),
    (C(0.96, 0.82, 0.24), C(0.42, 0.84, 0.30), C(0.24, 0.80, 0.92)),
    (C(0.50, 0.86, 0.30), C(0.98, 0.84, 0.26), C(0.26, 0.76, 0.95)),
)


def pen(color: QColor, width: float, cap=Qt.PenCapStyle.RoundCap, join=Qt.PenJoinStyle.RoundJoin) -> QPen:
    stroke = QPen(color, width, Qt.PenStyle.SolidLine, cap, join)
    stroke.setCosmetic(False)
    return stroke


OUTLINE = pen(INK, 2.0)


def fill_path(p: QPainter, path: QPainterPath, color: QColor) -> None:
    p.fillPath(path, color)


def stroke_path(p: QPainter, path: QPainterPath, stroke: QPen) -> None:
    p.strokePath(path, stroke)


def rect_path(x: float, y: float, w: float, h: float) -> QPainterPath:
    path = QPainterPath()
    path.addRect(QRectF(x, y, w, h))
    return path


def round_path(x: float, y: float, w: float, h: float, radius: float) -> QPainterPath:
    path = QPainterPath()
    path.addRoundedRect(QRectF(x, y, w, h), radius, radius)
    return path


def ellipse_path(x: float, y: float, w: float, h: float) -> QPainterPath:
    path = QPainterPath()
    path.addEllipse(QRectF(x, y, w, h))
    return path


def draw_band(painter: QPainter, model: PetModel) -> None:
    painter.setRenderHint(QPainter.RenderHint.Antialiasing, True)
    painter.setRenderHint(QPainter.RenderHint.TextAntialiasing, True)
    stage = model.stage_rect()
    draw_stage(painter, stage, model.solo_phase == "performing")
    draw_spotlights(painter, model)
    for actor in model.actors:
        performing = model.is_performing(actor.role)
        running = model.is_stage_bound(actor.role) and model.solo_phase in ("running", "returning")
        draw_actor(painter, actor, model, 1.85 if performing else 1.0, running)
    draw_particles(painter, model)


def draw_stage(p: QPainter, rect: tuple[float, float, float, float], lit: bool) -> None:
    x, y, w, h = rect
    min_x, min_y, max_x, max_y = x, y, x + w, y + h
    lip = (min_x, max_y - 28, w, 22)
    deck = (min_x + 8, min_y + 36, w - 16, h - 58)

    for leg_x in (min_x + 28, max_x - 40):
        leg = rect_path(leg_x, max_y - 18, 12, 16)
        fill_path(p, leg, WOOD_DARK)
        stroke_path(p, leg, pen(INK, 1.5))

    deck_path = round_path(*deck, 6)
    fill_path(p, deck_path, WOOD)
    stroke_path(p, deck_path, OUTLINE)
    for i in range(1, 6):
        px = deck[0] + deck[2] * i / 6
        plank = QPainterPath()
        plank.moveTo(px, deck[1] + 4)
        plank.lineTo(px, deck[1] + deck[3] - 4)
        stroke_path(p, plank, pen(C(0.55, 0.34, 0.18, 0.7), 1.2))

    lip_path = round_path(*lip, 4)
    fill_path(p, lip_path, WOOD_DARK)
    stroke_path(p, lip_path, OUTLINE)

    for box_x in (min_x + 6, max_x - 28):
        box = round_path(box_x, min_y + 48, 22, 34, 3)
        fill_path(p, box, SPEAKER)
        stroke_path(p, box, pen(INK, 1.5))
        stroke_path(p, ellipse_path(box_x + 5, min_y + 58, 12, 12), pen(WHITE, 1.3))

    lamp = LAMP_ON if lit else LAMP_OFF
    for lamp_x in (min_x + 70, min_x + w / 2, max_x - 70):
        pole = QPainterPath()
        pole.moveTo(lamp_x, min_y + 8)
        pole.lineTo(lamp_x, min_y + 34)
        stroke_path(p, pole, pen(INK, 1.6))
        bulb = ellipse_path(lamp_x - 7, min_y + 30, 14, 10)
        fill_path(p, bulb, lamp)
        stroke_path(p, bulb, pen(INK, 1.3))


def draw_spotlights(p: QPainter, model: PetModel) -> None:
    if model.solo_phase != "performing":
        return
    stage = model.stage_rect()
    for actor in model.actors:
        if not model.is_performing(actor.role):
            continue
        spot_x, _spot_y = model.stage_spot(actor.role)
        lamp_y = stage[1] - 42
        floor_y = stage[1] + 118

        rig = QPainterPath()
        rig.moveTo(spot_x, lamp_y - 10)
        rig.lineTo(spot_x, lamp_y)
        stroke_path(p, rig, pen(INK, 1.6))
        housing = round_path(spot_x - 9, lamp_y, 18, 12, 2)
        fill_path(p, housing, HOUSING)
        stroke_path(p, housing, pen(INK, 1.4))
        fill_path(p, ellipse_path(spot_x - 5, lamp_y + 7, 10, 6), BULB)

        beam = QPainterPath()
        beam.moveTo(spot_x - 5, lamp_y + 12)
        beam.lineTo(spot_x + 5, lamp_y + 12)
        beam.lineTo(spot_x + 48, floor_y)
        beam.lineTo(spot_x - 48, floor_y)
        beam.closeSubpath()
        fill_path(p, beam, BEAM)

        core = QPainterPath()
        core.moveTo(spot_x - 2.5, lamp_y + 12)
        core.lineTo(spot_x + 2.5, lamp_y + 12)
        core.lineTo(spot_x + 22, floor_y)
        core.lineTo(spot_x - 22, floor_y)
        core.closeSubpath()
        fill_path(p, core, CORE)
        fill_path(p, ellipse_path(spot_x - 40, floor_y - 10, 80, 18), POOL)


def draw_actor(p: QPainter, actor, model: PetModel, energy: float, running: bool) -> None:
    p.save()
    p.translate(actor.x, actor.y)
    p.scale(actor.facing, 1)
    size = ROLE_SIZE[actor.role]
    if actor.role == "drummer":
        draw_drummer(p, actor.anim, model.blink, energy, running, size)
    elif actor.role == "guitarist":
        draw_guitarist(p, actor.anim, model.blink, energy, running, size)
    elif actor.role == "keyboardist":
        draw_keyboardist(p, actor.anim, model.blink, energy, running, model, size)
    else:
        draw_singer(
            p,
            actor.anim,
            model.blink,
            energy,
            running,
            model.mouth_open and model.is_performing("singer"),
            size,
        )
    p.restore()


def draw_drummer(p: QPainter, t: float, blink: float, energy: float, running: bool, size: tuple[float, float]) -> None:
    beat = t * 7.2
    swing = math.sin(t * 10) if running else 0.0
    left_hit = (math.sin(beat) + 1) / 2
    right_hit = (math.sin(beat + math.pi) + 1) / 2
    duck_base = swing * 2 if running else ((3.5 if left_hit > 0.75 or right_hit > 0.75 else math.sin(beat) * 1.1))
    duck = duck_base * energy
    ox = -size[0] / 2
    oy = -size[1] / 2

    if not running and math.sin(t * 5.2) > -0.15:
        draw_diamond(p, ox + 22, oy + 12, 4.6)
        draw_diamond(p, ox + 90, oy + 16, 4.2)

    draw_stand(p, ox + 24, oy + 52, oy + 112)
    draw_stand(p, ox + 86, oy + 48, oy + 110)
    draw_tom(p, ox + 10, oy + 62, 34, 30)
    draw_tom(p, ox + 68, oy + 60, 32, 28)
    draw_cymbal(p, ox + 22, oy + 48 - left_hit * 7 * energy, -0.2 + left_hit * 0.4 * energy)
    draw_cymbal(p, ox + 92, oy + 44 - right_hit * 7 * energy, 0.22 - right_hit * 0.38 * energy)

    draw_body(p, ox + 56, oy + 68 + duck * 0.2, SHIRT_BLUE, swing)

    left_hand = (ox + 34, oy + 46 + left_hit * 12 * energy + swing * 3)
    right_hand = (ox + 78, oy + 44 + right_hit * 13 * energy - swing * 3)
    draw_limb(p, (ox + 46, oy + 62), left_hand)
    draw_limb(p, (ox + 66, oy + 62), right_hand)
    if not running:
        draw_stick(p, left_hand, -math.pi * 0.7 + left_hit * 1.05 * energy)
        draw_stick(p, right_hand, -math.pi * 0.2 - right_hit * 0.95 * energy)
    draw_hand(p, left_hand)
    draw_hand(p, right_hand)
    draw_head(p, ox + 56, oy + 34 + duck, blink, "drummer")

    kick = ellipse_path(ox + 28, oy + 72, 56, 48)
    fill_path(p, kick, WHITE)
    stroke_path(p, kick, OUTLINE)
    draw_beer(p, ox + 56, oy + 72 + 24 + 1)
    draw_foot_stand(p, ox + 24, oy + 114)
    draw_foot_stand(p, ox + 86, oy + 112)


def draw_beer(p: QPainter, cx: float, cy: float) -> None:
    mug = round_path(cx - 11, cy - 8, 18, 20, 2.5)
    fill_path(p, mug, BEER)
    stroke_path(p, mug, pen(INK, 1.4))
    handle = QPainterPath()
    # Arc from -70 to 70 degrees, center just right of the mug.
    handle.arcMoveTo(QRectF(cx - 11 + 18 + 1 - 5.2, cy - 5.2, 10.4, 10.4), -70)
    handle.arcTo(QRectF(cx - 11 + 18 + 1 - 5.2, cy - 5.2, 10.4, 10.4), -70, 140)
    stroke_path(p, handle, pen(INK, 1.5))
    for fx, fy in ((-6, -10), (0, -12), (6, -10)):
        foam = ellipse_path(cx + fx - 4, cy + fy - 3, 8, 6)
        fill_path(p, foam, FOAM)
        stroke_path(p, foam, pen(INK, 1.1))
    fill_path(p, ellipse_path(cx - 4, cy - 1, 2.2, 2.2), C(1, 1, 1, 0.8))
    fill_path(p, ellipse_path(cx + 2, cy + 4, 1.8, 1.8), C(1, 1, 1, 0.7))


def draw_tom(p: QPainter, x: float, y: float, w: float, h: float) -> None:
    shell = QPainterPath()
    shell.moveTo(x + 1, y + 7)
    shell.lineTo(x + 3, y + h)
    shell.lineTo(x + w - 3, y + h)
    shell.lineTo(x + w - 1, y + 7)
    shell.closeSubpath()
    fill_path(p, shell, PINK)
    stroke_path(p, shell, OUTLINE)
    head = ellipse_path(x, y, w, 12)
    fill_path(p, head, PINK)
    stroke_path(p, head, OUTLINE)


def draw_cymbal(p: QPainter, cx: float, cy: float, tilt: float) -> None:
    path = ellipse_path(-14, -4, 28, 8)
    transform = QTransform()
    transform.translate(cx, cy)
    transform.rotateRadians(tilt)
    path = transform.map(path)
    fill_path(p, path, CYMBAL)
    stroke_path(p, path, OUTLINE)


def draw_stand(p: QPainter, x: float, top: float, foot: float) -> None:
    pole = QPainterPath()
    pole.moveTo(x, top)
    pole.lineTo(x, foot - 4)
    stroke_path(p, pole, pen(INK, 1.7))


def draw_foot_stand(p: QPainter, x: float, y: float) -> None:
    foot = QPainterPath()
    foot.moveTo(x - 8, y)
    foot.lineTo(x, y - 6)
    foot.lineTo(x + 8, y)
    stroke_path(p, foot, pen(INK, 1.7))


def draw_stick(p: QPainter, origin: tuple[float, float], angle: float) -> None:
    tip = (origin[0] + math.cos(angle) * 16, origin[1] + math.sin(angle) * 16)
    path = QPainterPath()
    path.moveTo(*origin)
    path.lineTo(*tip)
    stroke_path(p, path, pen(STICK, 2.1))


def draw_guitarist(p: QPainter, t: float, blink: float, energy: float, running: bool, size: tuple[float, float]) -> None:
    ox = -size[0] / 2
    oy = -size[1] / 2
    if not running:
        draw_stripes(p, ox + 8, oy + 8, t, energy)
    bob = math.sin(t * 6.0) * 1.1 * energy
    swing = math.sin(t * 10) if running else 0.0
    head = (ox + 54, oy + 28 + bob)
    body = (ox + 56, oy + 70 + bob * 0.3)
    draw_body(p, body[0], body[1], SHIRT_GREEN, swing)
    draw_shoe(p, ox + 46 + swing * 4, oy + 108)
    draw_shoe(p, ox + 66 - swing * 4, oy + 110)
    strum = math.sin(t * 10.5) * 4.5 * energy
    strum_hand = (ox + 40, oy + 80 + strum)
    neck_hand = (ox + 98, oy + 70 - energy)
    draw_limb(p, (body[0] - 8, body[1]), strum_hand)
    draw_limb(p, (body[0] + 10, body[1] - 2), neck_hand)
    draw_guitar(p, ox + 20, oy + 60 + bob * 0.2)
    draw_hand(p, strum_hand)
    draw_hand(p, neck_hand)
    draw_head(p, head[0], head[1], blink, "guitarist")


def draw_stripes(p: QPainter, ox: float, oy: float, t: float, energy: float) -> None:
    slot = t * 1.6 * energy
    colors = STRIPE_PALETTES[int(slot) % len(STRIPE_PALETTES)]
    bars = ((0, 16), (22, 38), (46, 62))
    for i, (left, right) in enumerate(bars):
        path = QPainterPath()
        path.moveTo(ox + left + 16, oy)
        path.lineTo(ox + right + 16, oy)
        path.lineTo(ox + right, oy + 100)
        path.lineTo(ox + left, oy + 100)
        path.closeSubpath()
        color = QColor(colors[i])
        color.setAlphaF(0.92)
        fill_path(p, path, color)


def draw_guitar(p: QPainter, ox: float, oy: float) -> None:
    body = QPainterPath()
    body.moveTo(ox + 4, oy + 24)
    body.lineTo(ox + 16, oy + 6)
    body.lineTo(ox + 28, oy + 18)
    body.lineTo(ox + 52, oy + 14)
    body.lineTo(ox + 60, oy + 28)
    body.lineTo(ox + 46, oy + 40)
    body.lineTo(ox + 40, oy + 52)
    body.lineTo(ox + 20, oy + 46)
    body.lineTo(ox + 6, oy + 36)
    body.closeSubpath()
    fill_path(p, body, GUITAR_YELLOW)
    stroke_path(p, body, OUTLINE)
    fill_path(p, ellipse_path(ox + 20, oy + 36, 2.6, 2.6), INK)
    fill_path(p, ellipse_path(ox + 26, oy + 40, 2.6, 2.6), INK)

    neck = QPainterPath()
    neck.moveTo(ox + 54, oy + 18)
    neck.lineTo(ox + 92, oy + 10)
    neck.lineTo(ox + 94, oy + 18)
    neck.lineTo(ox + 56, oy + 26)
    neck.closeSubpath()
    fill_path(p, neck, WHITE)
    stroke_path(p, neck, pen(INK, 1.6, join=Qt.PenJoinStyle.RoundJoin))

    stock = round_path(ox + 90, oy + 7, 14, 14, 2)
    fill_path(p, stock, HEADSTOCK)
    stroke_path(p, stock, pen(INK, 1.5))
    fill_path(p, ellipse_path(ox + 94, oy + 4, 3.2, 3.2), INK)
    fill_path(p, ellipse_path(ox + 100, oy + 4, 3.2, 3.2), INK)


def draw_keyboardist(p, t, blink, energy, running, model: PetModel, size) -> None:
    ox = -size[0] / 2
    oy = -size[1] / 2
    bob = math.sin(t * 4.6) * 1.0 * energy
    swing = math.sin(t * 10) if running else 0.0
    if not running:
        draw_diamond(p, ox + 22, oy + 16 + bob, 4.4)
        draw_diamond(p, ox + 108, oy + 20 + bob, 4.6)
        draw_note(p, ox + 112, oy + 46 + math.sin(t * 3.2) * 2, NOTE_GREEN)
    draw_shoe(p, ox + 48 + swing * 3, oy + 108)
    draw_shoe(p, ox + 78 - swing * 3, oy + 110)
    draw_body(p, ox + 64, oy + 70 + bob * 0.2, SHIRT_YELLOW, swing)

    piano = (ox + 8, oy + 78, 112.0, 32.0)
    left_hand = (
        piano[0] + 18 + model.left_hand_target * 70,
        piano[1] + 12 + model.left_hand_dip * 3 * energy + math.sin(t * 7) * 1.2 * energy,
    )
    right_hand = (
        piano[0] + 18 + model.right_hand_target * 70,
        piano[1] + 13 + model.right_hand_dip * 3 * energy + math.sin(t * 7 + 1.2) * 1.2 * energy,
    )
    draw_limb(p, (ox + 52, oy + 68), (ox + 42, oy + 84 + swing * 3) if running else left_hand)
    draw_limb(p, (ox + 76, oy + 68), (ox + 86, oy + 84 - swing * 3) if running else right_hand)
    draw_keyboard(p, piano, set() if running else model.pressed_visual)
    if not running:
        draw_hand(p, left_hand)
        draw_hand(p, right_hand)
    draw_head(p, ox + 64, oy + 34 + bob, blink, "keyboardist")


def draw_keyboard(p: QPainter, piano: tuple[float, float, float, float], pressed: set[int]) -> None:
    body = round_path(*piano, 5)
    fill_path(p, body, WHITE)
    stroke_path(p, body, OUTLINE)
    keys = (piano[0] + 8, piano[1] + 4, piano[2] - 16, piano[3] - 12)
    whites = 8
    w = keys[2] / whites
    for i in range(whites):
        down = i in pressed
        rect = rect_path(keys[0] + i * w + 0.3, keys[1] + (1.2 if down else 0), w - 0.6, keys[3] - (1.2 if down else 0))
        fill_path(p, rect, WHITE)
        stroke_path(p, rect, pen(INK, 1.0))
    for i in (0, 1, 3, 4, 5):
        black = rect_path(keys[0] + (i + 1) * w - w * 0.26, keys[1], w * 0.48, keys[3] * 0.56)
        fill_path(p, black, INK)


def draw_singer(p, t, blink, energy, running, singing, size) -> None:
    ox = -size[0] / 2
    oy = -size[1] / 2
    swing = math.sin(t * 10) if running else 0.0
    bob = math.sin(t * (8.5 if singing else 4.2)) * (2.4 if singing else 1.0) * energy
    sway = math.sin(t * 6.2) * 3.2 * energy if singing else swing * 2
    draw_back_guitar(p, ox + 8, oy + 8 + bob * 0.2)
    draw_shoe(p, ox + 42 + swing * 4, oy + 104)
    draw_shoe(p, ox + 66 - swing * 4, oy + 106)
    draw_body(p, ox + 54 + sway * 0.15, oy + 74 + bob * 0.25, WHITE, swing, SINGER_PANTS)

    strap = QPainterPath()
    strap.moveTo(ox + 40, oy + 58 + bob * 0.2)
    strap.lineTo(ox + 68, oy + 86 + bob * 0.2)
    stroke_path(p, strap, pen(INK, 1.8))

    mic_lift = 8 * energy if singing else 0
    mic_hand = (ox + 70 + sway, oy + 52 - mic_lift + bob)
    free_hand = (ox + 32 - sway, oy + 86 + swing * 3)
    draw_limb(p, (ox + 64, oy + 70), mic_hand)
    draw_limb(p, (ox + 44, oy + 72), free_hand)
    draw_hand(p, free_hand)
    draw_mic(p, mic_hand, singing)
    draw_hand(p, mic_hand)
    if singing:
        draw_note(p, ox + 86, oy + 28 + math.sin(t * 5) * 3, NOTE_PINK)
    draw_head(p, ox + 54 + sway * 0.2, oy + 36 + bob, blink, "singer", singing)


def draw_back_guitar(p: QPainter, ox: float, oy: float) -> None:
    body = QPainterPath()
    body.moveTo(ox + 62, oy + 58)
    body.lineTo(ox + 84, oy + 52)
    body.lineTo(ox + 94, oy + 70)
    body.lineTo(ox + 80, oy + 88)
    body.lineTo(ox + 58, oy + 82)
    body.lineTo(ox + 52, oy + 66)
    body.closeSubpath()
    fill_path(p, body, BACK_GUITAR)
    stroke_path(p, body, OUTLINE)
    fill_path(p, ellipse_path(ox + 70, oy + 68, 3, 3), WHITE)

    neck = QPainterPath()
    neck.moveTo(ox + 64, oy + 56)
    neck.lineTo(ox + 28, oy + 16)
    neck.lineTo(ox + 36, oy + 12)
    neck.lineTo(ox + 72, oy + 52)
    neck.closeSubpath()
    fill_path(p, neck, WHITE)
    stroke_path(p, neck, pen(INK, 1.6, join=Qt.PenJoinStyle.RoundJoin))

    stock = QPainterPath()
    stock.moveTo(ox + 26, oy + 14)
    stock.lineTo(ox + 16, oy + 4)
    stock.lineTo(ox + 28, oy + 1)
    stock.lineTo(ox + 36, oy + 12)
    stock.closeSubpath()
    fill_path(p, stock, BACK_GUITAR)
    stroke_path(p, stock, pen(INK, 1.4, join=Qt.PenJoinStyle.RoundJoin))
    fill_path(p, ellipse_path(ox + 14, oy + 2, 3.2, 3.2), INK)
    fill_path(p, ellipse_path(ox + 20, oy - 1, 3.2, 3.2), INK)


def draw_mic(p: QPainter, point: tuple[float, float], raised: bool) -> None:
    top = (point[0] + (1 if raised else 5), point[1] - (16 if raised else 11))
    handle = QPainterPath()
    handle.moveTo(*point)
    handle.lineTo(*top)
    stroke_path(p, handle, pen(MIC, 2.6))
    head = ellipse_path(top[0] - 5, top[1] - 6.2, 10, 10)
    fill_path(p, head, MIC_HEAD)
    stroke_path(p, head, pen(INK, 1.4))
    fill_path(p, ellipse_path(top[0] - 2, top[1] - 3.4, 3, 3), C(1, 1, 1, 0.8))


def draw_head(p: QPainter, cx: float, cy: float, blink: float, look: str, mouth_open: bool = False) -> None:
    draw_hair(p, cx, cy, look)
    if look == "drummer":
        head = (cx - 16, cy - 15, 32, 30)
    elif look == "guitarist":
        head = (cx - 15, cy - 17, 30, 34)
    elif look == "keyboardist":
        head = (cx - 17, cy - 15, 34, 31)
    else:
        head = (cx - 16, cy - 16, 32, 32)
    face = ellipse_path(*head)
    fill_path(p, face, WHITE)
    stroke_path(p, face, OUTLINE)
    draw_hair(p, cx, cy, look)

    if look == "drummer":
        draw_eyes(p, cx, cy, blink, True, False)
        mouth = QPainterPath()
        mouth.arcMoveTo(QRectF(cx - 5.2, cy + 6 - 5.2, 10.4, 10.4), 18)
        mouth.arcTo(QRectF(cx - 5.2, cy + 6 - 5.2, 10.4, 10.4), 18, 144)
        stroke_path(p, mouth, pen(INK, 1.6))
        fill_path(p, ellipse_path(cx - 12, cy + 3, 4.5, 2.6), C(0.95, 0.40, 0.60, 0.8))
        fill_path(p, ellipse_path(cx + 7.5, cy + 3, 4.5, 2.6), C(0.95, 0.40, 0.60, 0.8))
        draw_glasses(p, cx, cy, "round")
        draw_headband(p, cx, cy)
    elif look == "guitarist":
        draw_eyes(p, cx, cy, blink, False, True)
        brow = QPainterPath()
        brow.moveTo(cx - 10, cy - 6)
        brow.lineTo(cx - 4, cy - 7.5)
        brow.moveTo(cx + 3, cy - 5)
        brow.lineTo(cx + 10, cy - 4)
        stroke_path(p, brow, pen(INK, 1.4))
        smirk = QPainterPath()
        smirk.moveTo(cx - 4, cy + 7)
        smirk.quadTo(cx + 1, cy + 9, cx + 6, cy + 5.5)
        stroke_path(p, smirk, pen(INK, 1.6))
        fill_path(p, ellipse_path(cx + 8, cy + 4, 1.8, 1.8), INK)
        draw_glasses(p, cx, cy, "square")
    elif look == "keyboardist":
        draw_eyes(p, cx, cy, blink, False, False)
        draw_glasses(p, cx, cy, "round")
        draw_side_cap(p, cx, cy)
        mouth = QPainterPath()
        mouth.arcMoveTo(QRectF(cx - 3.6, cy + 7 - 3.6, 7.2, 7.2), 25)
        mouth.arcTo(QRectF(cx - 3.6, cy + 7 - 3.6, 7.2, 7.2), 25, 130)
        stroke_path(p, mouth, pen(INK, 1.5))
    else:
        draw_eyes(p, cx, cy, blink, True, False)
        brow = QPainterPath()
        brow.moveTo(cx - 11, cy - 6)
        brow.quadTo(cx - 7, cy - 8, cx - 3, cy - 6.5)
        brow.moveTo(cx + 3, cy - 6.5)
        brow.quadTo(cx + 7, cy - 8, cx + 11, cy - 6)
        stroke_path(p, brow, pen(INK, 1.4))
        if mouth_open:
            fill_path(p, ellipse_path(cx - 4.2, cy + 5, 8.4, 7.2), INK)
        else:
            mouth = QPainterPath()
            mouth.arcMoveTo(QRectF(cx - 4.4, cy + 6.5 - 4.4, 8.8, 8.8), 20)
            mouth.arcTo(QRectF(cx - 4.4, cy + 6.5 - 4.4, 8.8, 8.8), 20, 140)
            stroke_path(p, mouth, pen(INK, 1.6))


def draw_eyes(p: QPainter, cx: float, cy: float, blink: float, wide: bool, sleepy: bool) -> None:
    if blink > 0.55:
        lids = QPainterPath()
        lids.moveTo(cx - 8, cy - 1)
        lids.lineTo(cx - 3, cy - 1)
        lids.moveTo(cx + 3, cy - 1)
        lids.lineTo(cx + 8, cy - 1)
        stroke_path(p, lids, pen(INK, 1.6))
        return
    h = 4.4 if wide else (2.4 if sleepy else 3.6)
    w = 3.6 if wide else 3.1
    fill_path(p, ellipse_path(cx - 8, cy - h / 2, w, h), INK)
    fill_path(p, ellipse_path(cx + 4.6, cy - h / 2, w, h), INK)


def draw_hair(p: QPainter, cx: float, cy: float, look: str) -> None:
    hair = QPainterPath()
    if look == "drummer":
        hair.moveTo(cx - 17, cy - 2)
        hair.quadTo(cx - 20, cy - 10, cx - 14, cy - 16)
        hair.quadTo(cx - 8, cy - 24, cx + 2, cy - 22)
        hair.quadTo(cx + 12, cy - 24, cx + 16, cy - 14)
        hair.quadTo(cx + 20, cy - 8, cx + 17, cy - 1)
        hair.quadTo(cx, cy - 10, cx - 17, cy - 2)
    elif look == "guitarist":
        hair.moveTo(cx - 15, cy - 4)
        hair.quadTo(cx - 18, cy - 14, cx - 8, cy - 18)
        hair.quadTo(cx + 2, cy - 22, cx + 14, cy - 12)
        hair.quadTo(cx + 18, cy - 8, cx + 15, cy - 2)
        hair.quadTo(cx + 6, cy - 6, cx - 2, cy - 8)
        hair.quadTo(cx - 8, cy - 10, cx - 15, cy - 4)
    elif look == "keyboardist":
        hair.moveTo(cx - 16, cy + 1)
        hair.quadTo(cx - 18, cy - 2, cx - 15, cy - 8)
        hair.lineTo(cx - 12, cy - 4)
        hair.closeSubpath()
        hair.moveTo(cx + 16, cy + 2)
        hair.quadTo(cx + 18, cy - 1, cx + 14, cy - 7)
        hair.lineTo(cx + 11, cy - 3)
        hair.closeSubpath()
    else:
        hair.moveTo(cx - 17, cy + 2)
        hair.quadTo(cx - 20, cy - 4, cx - 16, cy - 12)
        hair.quadTo(cx - 16, cy - 22, cx - 2, cy - 22)
        hair.quadTo(cx + 12, cy - 24, cx + 16, cy - 12)
        hair.quadTo(cx + 20, cy - 4, cx + 17, cy + 3)
        hair.lineTo(cx + 12, cy - 2)
        hair.quadTo(cx + 10, cy - 8, cx + 4, cy - 10)
        hair.quadTo(cx - 1, cy - 14, cx - 8, cy - 8)
        hair.quadTo(cx - 12, cy - 6, cx - 13, cy - 1)
        hair.closeSubpath()
    fill_path(p, hair, INK)


def draw_glasses(p: QPainter, cx: float, cy: float, style: str) -> None:
    if style == "round":
        left = (cx - 12, cy - 6, 10, 9)
        right = (cx + 2, cy - 6, 10, 9)
        stroke_path(p, ellipse_path(*left), pen(INK, 1.5))
        stroke_path(p, ellipse_path(*right), pen(INK, 1.5))
    else:
        left = (cx - 12, cy - 5.5, 10, 8)
        right = (cx + 2, cy - 5.5, 10, 8)
        stroke_path(p, round_path(*left, 1.6), pen(INK, 1.5))
        stroke_path(p, round_path(*right, 1.6), pen(INK, 1.5))
    bridge = QPainterPath()
    bridge.moveTo(left[0] + left[2], left[1] + left[3] / 2)
    bridge.lineTo(right[0], right[1] + right[3] / 2)
    stroke_path(p, bridge, pen(INK, 1.3))


def draw_headband(p: QPainter, cx: float, cy: float) -> None:
    band = QPainterPath()
    band.moveTo(cx - 15, cy - 7)
    band.quadTo(cx, cy - 11, cx + 15, cy - 6)
    stroke_path(p, band, pen(HEADBAND, 3.2))
    stroke_path(p, band, pen(INK, 1.1))
    knot = ellipse_path(cx + 12, cy - 8, 5, 4)
    fill_path(p, knot, HEADBAND)
    stroke_path(p, knot, pen(INK, 1.0))


def draw_side_cap(p: QPainter, cx: float, cy: float) -> None:
    p.save()
    p.translate(cx, cy - 2)
    p.rotate(22)
    crown = QPainterPath()
    crown.moveTo(-15, 1)
    crown.quadTo(0, -16, 14, 0)
    crown.lineTo(12, 3)
    crown.quadTo(0, -2, -13, 4)
    crown.closeSubpath()
    fill_path(p, crown, CAP_BLUE)
    stroke_path(p, crown, pen(INK, 1.6, join=Qt.PenJoinStyle.RoundJoin))
    brim = QPainterPath()
    brim.moveTo(8, 1)
    brim.quadTo(18, 0, 24, 6)
    brim.quadTo(16, 8, 8, 5)
    brim.closeSubpath()
    fill_path(p, brim, CAP_BLUE)
    stroke_path(p, brim, pen(INK, 1.5, join=Qt.PenJoinStyle.RoundJoin))
    fill_path(p, ellipse_path(-2, -14, 4, 3), INK)
    p.restore()


def draw_body(p: QPainter, cx: float, cy: float, shirt: QColor, run: float, pant: QColor | None = None) -> None:
    neck = QPainterPath()
    neck.moveTo(cx, cy - 16)
    neck.lineTo(cx, cy - 10)
    stroke_path(p, neck, pen(INK, 1.6))
    torso = round_path(cx - 13, cy - 10, 26, 24, 7)
    fill_path(p, torso, shirt)
    stroke_path(p, torso, OUTLINE)
    collar = QPainterPath()
    collar.moveTo(cx - 6, cy - 9)
    collar.lineTo(cx, cy - 3)
    collar.lineTo(cx + 6, cy - 9)
    stroke_path(p, collar, pen(INK, 1.4))
    hem = QPainterPath()
    hem.moveTo(cx - 10, cy + 10)
    hem.lineTo(cx + 10, cy + 10)
    stroke_path(p, hem, pen(INK, 1.2))
    leg_color = pant or PANTS
    left = round_path(cx - 11, cy + 12 + run * 2, 8, 14, 3)
    right = round_path(cx + 3, cy + 12 - run * 2, 8, 14, 3)
    fill_path(p, left, leg_color)
    fill_path(p, right, leg_color)
    stroke_path(p, left, pen(INK, 1.5))
    stroke_path(p, right, pen(INK, 1.5))


def draw_shoe(p: QPainter, x: float, y: float) -> None:
    shoe = ellipse_path(x - 6, y - 3, 12, 6)
    fill_path(p, shoe, WHITE)
    stroke_path(p, shoe, pen(INK, 1.4))


def draw_limb(p: QPainter, start: tuple[float, float], end: tuple[float, float]) -> None:
    path = QPainterPath()
    path.moveTo(*start)
    path.quadTo((start[0] + end[0]) / 2, (start[1] + end[1]) / 2 + 2, end[0], end[1])
    stroke_path(p, path, pen(INK, 6.2))
    stroke_path(p, path, pen(WHITE, 3.6))


def draw_hand(p: QPainter, point: tuple[float, float]) -> None:
    hand = ellipse_path(point[0] - 4.2, point[1] - 3.4, 8.4, 6.8)
    fill_path(p, hand, WHITE)
    stroke_path(p, hand, pen(INK, 1.4))


def draw_diamond(p: QPainter, x: float, y: float, size: float) -> None:
    path = QPainterPath()
    path.moveTo(x, y - size)
    path.lineTo(x + size * 0.7, y)
    path.lineTo(x, y + size)
    path.lineTo(x - size * 0.7, y)
    path.closeSubpath()
    fill_path(p, path, SPARK)


def draw_note(p: QPainter, x: float, y: float, color: QColor) -> None:
    font = QFont()
    font.setPixelSize(12)
    font.setBold(True)
    p.setFont(font)
    p.setPen(color)
    p.drawText(QRectF(x - 8, y - 8, 16, 16), Qt.AlignmentFlag.AlignCenter, "♪")


def draw_particles(p: QPainter, model: PetModel) -> None:
    font = QFont()
    font.setPixelSize(12)
    font.setBold(True)
    p.setFont(font)
    for particle in model.particles:
        age = model.now - particle.born
        progress = age / particle.life
        color = C(particle.color[0], particle.color[1], particle.color[2], max(0.0, 1 - progress))
        p.setPen(color)
        x = particle.x + particle.drift * progress
        y = particle.y - progress * 24
        p.drawText(QRectF(x - 8, y - 8, 16, 16), Qt.AlignmentFlag.AlignCenter, particle.glyph)
