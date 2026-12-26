#!/usr/bin/env python3
"""Startet Godot mit echtem Bild, aber ohne Fenster und ohne den Fokus zu nehmen (nur macOS).
python3 werkzeuge/ohne_fenster.py <Godot> <Angaben …>   zum Beispiel: … Godot --path . -s tests/blick.gd -- <Ordner> rom

Godot kann sein Bild in den Editor einbetten und öffnet dann selbst kein Fenster. Dafür will es einen Editor,
mit dem es spricht. Hier hört nur jemand zu und wirft alles weg."""
import os, socket, subprocess, sys, threading

s = socket.socket()
s.bind(("127.0.0.1", 0))
s.listen(1)


def lies():
    c, _ = s.accept()
    try:
        while c.recv(65536):
            pass
    except OSError:
        pass


threading.Thread(target=lies, daemon=True).start()
fest = ["--audio-driver", "Dummy", "--embedded", "--remote-debug", "tcp://127.0.0.1:%d" % s.getsockname()[1],
        "--wid", "1", "--editor-pid", str(os.getpid())]
sys.exit(subprocess.call([sys.argv[1]] + fest + sys.argv[2:]))
