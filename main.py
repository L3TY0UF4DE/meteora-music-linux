#!/usr/bin/env python3
"""Meteora Music for Linux — entrypoint.

Requires PySide6 (Qt 6). Start it with:
    python3 main.py
"""

from __future__ import annotations

import os
import sys
from pathlib import Path

# Use Qt Quick Controls' styleable Basic style; the app draws its own surfaces.
os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")
os.environ.setdefault("QT_LOGGING_RULES", "qt.qml.connections.warning=false")

from PySide6.QtCore import QUrl  # noqa: E402
from PySide6.QtGui import QGuiApplication  # noqa: E402
from PySide6.QtQml import QQmlApplicationEngine  # noqa: E402

from meteora.app import AppBridge  # noqa: E402


def main() -> int:
    app = QGuiApplication(sys.argv)
    app.setApplicationName("Meteora Music")
    app.setOrganizationName("Meteora")
    app.setApplicationDisplayName("Meteora Music")

    bridge = AppBridge()
    engine = QQmlApplicationEngine()
    engine.rootContext().setContextProperty("app", bridge)

    root = Path(__file__).resolve().parent
    engine.load(QUrl.fromLocalFile(str(root / "qml" / "Main.qml")))
    if not engine.rootObjects():
        print("Meteora Music: could not load the QML interface.", file=sys.stderr)
        return 1
    return app.exec()


if __name__ == "__main__":
    raise SystemExit(main())
