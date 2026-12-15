#!/usr/bin/env python
"""Fetches godot-cpp at the commit this extension is pinned to.

Run from anywhere:  python native/tools/bootstrap.py
The checkout lands in native/thirdparty/godot-cpp (ignored by git and by Godot).
"""
import os
import subprocess
import sys

REPO = "https://github.com/godotengine/godot-cpp"
# godot-cpp master, synced with upstream 4.8-stable. It ships the 4.7 API JSON that
# matches the project's pinned Godot 4.7.2 exactly (checked field by field against
# `godot --dump-extension-api`); SConstruct selects it with api_version=4.7.
COMMIT = "7d69bf214ce5f4bd2a75ce9047f606bdd536e679"

here = os.path.dirname(os.path.abspath(__file__))
dest = os.path.normpath(os.path.join(here, "..", "thirdparty", "godot-cpp"))


def run(*args, cwd=None):
    print("+", " ".join(args))
    subprocess.check_call(list(args), cwd=cwd)


def main():
    if not os.path.isdir(os.path.join(dest, ".git")):
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        run("git", "clone", "--filter=blob:none", REPO, dest)
    head = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=dest).decode().strip()
    if head != COMMIT:
        run("git", "fetch", "origin", cwd=dest)
        run("git", "checkout", "-q", COMMIT, cwd=dest)
    print("godot-cpp is at", COMMIT)
    gdignore = os.path.join(os.path.dirname(dest), ".gdignore")
    if not os.path.exists(gdignore):
        open(gdignore, "w").close()


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as e:
        print("bootstrap failed:", e, file=sys.stderr)
        sys.exit(1)
