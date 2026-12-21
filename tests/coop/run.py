"""Run from repository root with the bundled Windows console executable."""
import argparse
import json
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import time

parser = argparse.ArgumentParser()
parser.add_argument("counts", nargs="*", type=int, default=list(range(2, 7)))
parser.add_argument("--godot", default="Godot_v4.7.2-stable_win64_console.exe")
parser.add_argument("--raid", action="store_true")
parser.add_argument("--ehis", action="store_true", help="Enable the Drifter swarm on the authoritative raid")
parser.add_argument("--impair", action="store_true")
parser.add_argument("--rejoin", action="store_true")
parser.add_argument("--restart", action="store_true", help="Exit the deployed guest process and restart from its original profile")
parser.add_argument("--trade", action="store_true", help="Exercise a guest drop, a contested pickup and host-first extraction")
parser.add_argument("--offline-death", action="store_true", help="Disconnect a guest and settle their death before they reconnect")
parser.add_argument("--seats", action="store_true", help="Exercise ground and aircraft controls with two full raid scenes")
parser.add_argument("--light", action="store_true", help="Host loads the raid, guests consume snapshots and send input without loading terrain")
parser.add_argument("--badlands", action="store_true", help="Verify the same installed household pickup on both peers")
args = parser.parse_args()
if args.ehis and not (args.raid or args.light):
    parser.error("--ehis requires --raid or --light")
if args.badlands and not args.trade:
    parser.error("Use 2 --raid --trade --badlands")
if args.restart and (args.light or args.counts != [2] or args.trade or args.seats or args.offline_death or args.rejoin):
    parser.error("Use 2 --restart with optional --raid")
if args.trade and (not args.raid or args.light or args.counts != [2]):
    parser.error("Use 2 --raid --trade")
if args.offline_death and (not args.raid or args.light or args.counts != [2] or args.trade):
    parser.error("Use 2 --raid --offline-death")
if args.seats and (not args.raid or args.light or args.counts != [2] or args.trade or args.offline_death):
    parser.error("Use 2 --raid --seats")
for count in args.counts:
    assert 2 <= count <= 6
    root = Path(tempfile.mkdtemp(prefix="party-", dir=".godot")).resolve()
    print(root, flush=True)
    jobs = []
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(("127.0.0.1", 0))
        port = str(sock.getsockname()[1])
    try:
        for i in range(count):
            folder = root / str(i)
            folder.mkdir()
            log = folder / "console.txt"
            with log.open("wb") as out:
                proc = subprocess.Popen(
                    [str(Path(args.godot).resolve()), "--headless", "--path", ".",
                     "--log-file", str(folder / "godot.log"), "--max-fps", "60",
                     "res://tests/coop/peer.tscn", "--", "guest" if i else "host", str(count), port] + (["light" if args.light and i else "raid"] if args.raid or args.light else []) + (["--ehis"] if args.ehis else []),
                    stdout=out, stderr=subprocess.STDOUT,
                    env=dict(os.environ, APPDATA=str(folder), LOCALAPPDATA=str(folder),
                             LH_COOP_IMPAIR=str(int(args.impair)), LH_COOP_REJOIN=str(int(args.rejoin)),
                             LH_COOP_TRADE=str(int(args.trade)), LH_COOP_OFFLINE_DEATH=str(int(args.offline_death)),
                             LH_COOP_RIVER=str(int(args.badlands)),
                             LH_COOP_SEATS=str(int(args.seats)), LH_COOP_RESTART=str(int(args.restart))))
            jobs.append((proc, log))
            if i == 0:
                until = time.monotonic() + 150
                while "COOP_LISTENING" not in log.read_text(errors="replace"):
                    if proc.poll() is not None or time.monotonic() > until or "SCRIPT ERROR" in log.read_text(errors="replace"):
                        raise RuntimeError(log.read_text(errors="replace")[:2000])
                    time.sleep(.25)
        if args.restart:
            proc, log = jobs[1]
            if proc.wait(timeout=450) != 0 or "COOP_RESTART" not in log.read_text(errors="replace"):
                raise RuntimeError(log.read_text(errors="replace")[-1400:])
            with log.open("ab") as out:
                replacement = subprocess.Popen(proc.args, stdout=out, stderr=subprocess.STDOUT,
                    env=dict(os.environ, APPDATA=str(log.parent), LOCALAPPDATA=str(log.parent),
                             LH_COOP_RESTART="2", LH_COOP_ORIGINAL=str(proc.pid)))
            jobs[1] = (replacement, log)
        surfaces = []
        washes = []
        for proc, log in jobs:
            code = proc.wait(timeout=500 if args.raid or args.light else 300)
            data = log.read_text(errors="replace")
            rows = [json.loads(line[12:]) for line in data.splitlines() if line.startswith("COOP_RESULT ")]
            errors = [line for line in data.splitlines() if line.startswith(("ERROR:", "SCRIPT ERROR")) and "root certificate store" not in line]
            if code or errors or len(rows) != 1 or not rows[0]["passed"]:
                raise RuntimeError(data[:800] + data[-1600:])
            if args.badlands:
                washes.extend(line for line in data.splitlines() if line.startswith("COOP_WASH "))
                surfaces.extend(line.split()[1:3] for line in data.splitlines() if line.startswith("COOP_SURFACES "))
            print(json.dumps(rows[0]), flush=True)
        if args.badlands:
            if len(washes)!=2 or washes[0]!=washes[1]:
                raise RuntimeError(f"Peers disagree on seasonal water levels {washes}")
            print(washes[0], flush=True)
        if args.badlands and (len(surfaces)!=2 or surfaces[0]!=surfaces[1]):
            raise RuntimeError(f"Different installed surface inventories on the two peers {surfaces}")
    finally:
        for proc, _ in jobs:
            if proc.poll() is None:
                proc.terminate()
                proc.wait()
