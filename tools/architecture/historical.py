"""Supply missing Phase 2 files from an explicit Git revision for one verification."""
from contextlib import contextmanager
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile

import phase2


@contextmanager
def with_phase2(revision):
    if not revision:
        yield
        return
    live = phase2.BASE
    root = phase2.ROOT
    prefix = live.relative_to(root).as_posix() + "/"

    def git(*args):
        return ["git", "-C", str(root), *args]

    commit = subprocess.check_output(
        git("rev-parse", "--verify", "--end-of-options", revision + "^{commit}"),
        text=True).strip()
    with tempfile.TemporaryDirectory(prefix="last-haul-evidence-") as temp:
        archive = Path(temp) / "phase2"
        if live.is_dir():
            shutil.copytree(live, archive)
        count = 0
        with subprocess.Popen(git("archive", "--format=tar", commit, prefix), stdout=subprocess.PIPE) as process:
            with tarfile.open(fileobj=process.stdout, mode="r|") as files:
                for member in files:
                    if not member.isfile() or not member.name.startswith(prefix):
                        continue
                    target = (archive / member.name[len(prefix):]).resolve()
                    if not target.is_relative_to(archive) or target.exists():
                        continue
                    target.parent.mkdir(exist_ok=True, parents=True)
                    with files.extractfile(member) as source, target.open("xb") as dest:
                        shutil.copyfileobj(source, dest)
                    count += 1
            process.stdout.read()
            process.stdout.close()
            if process.wait():
                raise ValueError("Incomplete historical archive")
        print(f"Using {count} missing Phase 2 files from {commit}. Live files take precedence.")
        phase2.BASE = archive
        try:
            yield
        finally:
            phase2.BASE = live
