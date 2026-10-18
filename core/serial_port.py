"""Cross-platform serial-port resolution for the UART tools.

Historically the tools defaulted to a Windows ``COM3``/``COM5`` port. This helper
picks a sensible port on Linux and macOS too: an explicit ``--port`` wins, then
the ``SCOOTER_PORT`` environment variable, then the first auto-detected USB-TTL
adapter (``/dev/ttyUSB*``, ``/dev/ttyACM*``, ``/dev/tty.*``, ``COM*``).
"""
from __future__ import annotations

import os


def resolve_serial_port(preferred: str | None = None) -> str:
    if preferred:
        return preferred
    env = os.environ.get("SCOOTER_PORT")
    if env:
        return env
    try:
        from serial.tools import list_ports
    except Exception as exc:  # pragma: no cover - pyserial always present at runtime
        raise SystemExit("pyserial is required for serial tools (pip install pyserial)") from exc
    ports = list(list_ports.comports())
    if not ports:
        raise SystemExit(
            "no serial port found - plug in the USB-TTL adapter, pass --port, "
            "or set SCOOTER_PORT"
        )
    preferred_tags = ("ttyUSB", "ttyACM", "tty.", "usbserial", "usbmodem", "COM")
    for port in ports:
        device = port.device or ""
        if any(tag in device for tag in preferred_tags):
            return device
    return ports[0].device
