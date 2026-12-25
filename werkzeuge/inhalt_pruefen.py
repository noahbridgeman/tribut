"""Nennt alle eingelesenen Dateien in der gebauten App, zu denen es im Git keine Vorlage gibt.
Aufruf im Projektordner: python3 -I werkzeuge/inhalt_pruefen.py <tribut.pck>"""
import os, re, subprocess, sys

daten = open(sys.argv[1], "rb").read()
drin = {m.decode("utf-8", "replace") for m in re.findall(rb"\.godot/imported/([^\x00/]{1,200}?)-[0-9a-f]{32}\.", daten)}
git = subprocess.run(["git", "ls-files", "-z"], capture_output=True, check=True).stdout.decode().split("\0")
bekannt = {os.path.basename(p) for p in git}
if not drin:
    print("keine eingelesenen Dateien gefunden, Prüfung greift nicht")
for n in sorted(drin - bekannt):
    print(n)
