from __future__ import annotations

import sys
import time

from PySide6.QtCore import Qt, QTimer
from PySide6.QtGui import QAction, QColor, QCursor, QFont, QGuiApplication, QIcon, QPainter, QPixmap
from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon, QWidget

from .model import PetModel
from .renderer import draw_band


def preferred_screen():
    pos = QCursor.pos()
    screen = QGuiApplication.screenAt(pos)
    return screen or QGuiApplication.primaryScreen()


class PetOverlay(QWidget):
    def __init__(self, model: PetModel) -> None:
        super().__init__()
        self.model = model
        self.setWindowTitle("桌面小宠物")
        self.setWindowFlags(
            Qt.WindowType.FramelessWindowHint
            | Qt.WindowType.WindowStaysOnTopHint
            | Qt.WindowType.Tool
            | Qt.WindowType.WindowDoesNotAcceptFocus
        )
        self.setAttribute(Qt.WidgetAttribute.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WidgetAttribute.WA_ShowWithoutActivating, True)
        self.setAttribute(Qt.WidgetAttribute.WA_NoSystemBackground, True)
        self.setMouseTracking(True)
        self._click_through = True
        self._place_on_screen()

        self.timer = QTimer(self)
        self.timer.timeout.connect(self._tick)
        self.timer.start(33)

        self.mouse_timer = QTimer(self)
        self.mouse_timer.timeout.connect(self._update_passthrough)
        self.mouse_timer.start(33)

    def _place_on_screen(self) -> None:
        screen = preferred_screen()
        geo = screen.availableGeometry()
        self.setGeometry(geo)
        self.model.set_stage(float(geo.width()), float(geo.height()))

    def showEvent(self, event) -> None:  # noqa: N802
        super().showEvent(event)
        self._apply_native_style()
        self._set_click_through(True)

    def paintEvent(self, event) -> None:  # noqa: N802
        painter = QPainter(self)
        painter.setCompositionMode(QPainter.CompositionMode.CompositionMode_Source)
        painter.fillRect(self.rect(), QColor(0, 0, 0, 0))
        painter.setCompositionMode(QPainter.CompositionMode.CompositionMode_SourceOver)
        draw_band(painter, self.model)

    def _tick(self) -> None:
        self.model.tick()
        self.update()

    def _local_mouse(self) -> tuple[float, float]:
        pos = self.mapFromGlobal(QCursor.pos())
        return float(pos.x()), float(pos.y())

    def _update_passthrough(self) -> None:
        if not self.isVisible():
            return
        x, y = self._local_mouse()
        role = self.model.role_at(x, y) if self.rect().contains(int(x), int(y)) else None
        self.model.hovered_role = role
        self._set_click_through(role is None)

    def mousePressEvent(self, event) -> None:  # noqa: N802
        if event.button() == Qt.MouseButton.LeftButton:
            role = self.model.role_at(event.position().x(), event.position().y())
            if role:
                self.model.start_solo(role)
        super().mousePressEvent(event)

    def contextMenuEvent(self, event) -> None:  # noqa: N802
        role = self.model.role_at(event.pos().x(), event.pos().y())
        if role:
            self.model.hovered_role = role
        menu = QMenu(self)
        if self.model.can_call_band:
            together = QAction("兄弟们一起来！", menu)
            together.triggered.connect(self.model.call_band_together)
            menu.addAction(together)
        solo = QAction("solo一段", menu)
        solo.triggered.connect(lambda: self.model.start_solo(self.model.hovered_role))
        menu.addAction(solo)
        menu.addSeparator()
        quit_action = QAction("退出小宠物", menu)
        quit_action.triggered.connect(QApplication.instance().quit)
        menu.addAction(quit_action)
        menu.exec(event.globalPos())

    def _apply_native_style(self) -> None:
        if sys.platform != "win32":
            return
        import ctypes

        hwnd = int(self.winId())
        gwl_exstyle = -20
        ws_ex_layered = 0x00080000
        ws_ex_toolwindow = 0x00000080
        ws_ex_noactivate = 0x08000000
        user32 = ctypes.windll.user32
        style = user32.GetWindowLongW(hwnd, gwl_exstyle)
        user32.SetWindowLongW(hwnd, gwl_exstyle, style | ws_ex_layered | ws_ex_toolwindow | ws_ex_noactivate)

    def _set_click_through(self, enabled: bool) -> None:
        if enabled == self._click_through and sys.platform == "win32":
            # Still refresh on Windows because the native style can be reset.
            pass
        self._click_through = enabled
        self.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents, enabled)
        if sys.platform != "win32":
            return
        import ctypes

        hwnd = int(self.winId())
        gwl_exstyle = -20
        ws_ex_transparent = 0x00000020
        ws_ex_layered = 0x00080000
        user32 = ctypes.windll.user32
        style = user32.GetWindowLongW(hwnd, gwl_exstyle)
        style |= ws_ex_layered
        if enabled:
            style |= ws_ex_transparent
        else:
            style &= ~ws_ex_transparent
        user32.SetWindowLongW(hwnd, gwl_exstyle, style)


def tray_icon() -> QIcon:
    pixmap = QPixmap(64, 64)
    pixmap.fill(QColor(0, 0, 0, 0))
    painter = QPainter(pixmap)
    painter.setRenderHint(QPainter.RenderHint.Antialiasing, True)
    font = QFont()
    font.setPixelSize(42)
    painter.setFont(font)
    painter.drawText(pixmap.rect(), Qt.AlignmentFlag.AlignCenter, "🎸")
    painter.end()
    return QIcon(pixmap)


class BandTray:
    def __init__(self, overlay: PetOverlay) -> None:
        self.overlay = overlay
        self.tray = QSystemTrayIcon(tray_icon())
        self.tray.setToolTip("桌面乐队")
        menu = QMenu()
        toggle = QAction("显示 / 隐藏", menu)
        toggle.triggered.connect(self.toggle_visible)
        solo = QAction("solo一段", menu)
        solo.triggered.connect(self.solo_once)
        quit_action = QAction("退出", menu)
        quit_action.triggered.connect(QApplication.instance().quit)
        menu.addAction(toggle)
        menu.addAction(solo)
        menu.addSeparator()
        menu.addAction(quit_action)
        self.tray.setContextMenu(menu)
        self.tray.show()

    def toggle_visible(self) -> None:
        if self.overlay.isVisible():
            self.overlay.hide()
        else:
            self.overlay._place_on_screen()
            self.overlay.show()
            self.overlay.raise_()

    def solo_once(self) -> None:
        model = self.overlay.model
        role = model.hovered_role
        if role is None and model.actors:
            role = min(
                model.actors,
                key=lambda actor: (actor.x - model.stage_w) ** 2 + (actor.y - model.stage_h) ** 2,
            ).role
        model.start_solo(role)
        if not self.overlay.isVisible():
            self.overlay.show()
        self.overlay.raise_()


def render_snapshot(path: str, mode: str = "idle") -> None:
    app = QApplication.instance() or QApplication(sys.argv)
    model = PetModel()
    model.start()
    model.set_stage(1280, 800)
    # Freeze a readable pose, then optionally jump into a performance.
    for _ in range(8):
        model.tick()
    if mode != "idle":
        role = "keyboardist" if mode == "ensemble" else mode
        model.start_solo(role)
        if mode == "ensemble":
            model.hovered_role = role
            model.call_band_together()
        # Advance until everyone is on stage and performing.
        deadline = time.perf_counter() + 8
        while model.solo_phase != "performing" and time.perf_counter() < deadline:
            model.tick()
        for _ in range(18):
            model.tick()

    image = QPixmap(1280, 800)
    image.fill(QColor(214, 214, 214))
    painter = QPainter(image)
    draw_band(painter, model)
    painter.end()
    if not image.save(path):
        raise RuntimeError(f"failed to write snapshot: {path}")
    app.quit()


def run() -> None:
    QApplication.setHighDpiScaleFactorRoundingPolicy(Qt.HighDpiScaleFactorRoundingPolicy.PassThrough)
    app = QApplication(sys.argv)
    app.setQuitOnLastWindowClosed(False)
    app.setApplicationName("桌面小宠物")

    model = PetModel()
    model.start()
    overlay = PetOverlay(model)
    overlay.show()
    tray = BandTray(overlay)
    overlay._tray = tray
    sys.exit(app.exec())
