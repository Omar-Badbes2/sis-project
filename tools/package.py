"""Build and check the Blackboard ZIP from one committed SIS revision."""
from hashlib import sha256
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "00210304114 - OMAR - BADUBAIS.zip"
PREFIX = "sis-project/"


def git(*args):
    return check_output(["git", *args], cwd=ROOT)


def package():
    if git("status", "--porcelain", "--untracked-files=normal"):
        raise SystemExit("Commit or set aside workspace changes before packaging.")
    revision = git("rev-parse", "HEAD").decode().strip()
    tracked = {}
    for entry in git("ls-tree", "-rz", revision).split(b"\0"):
        if not entry:
            continue
        details, name = entry.decode().split("\t", 1)
        mode, kind, blob = details.split()
        path = Path(name)
        if (kind != "blob" or mode not in {"100644", "100755"}
                or "build" in path.parts or path.suffix in {".log", ".zip", ".pem", ".key"}
                or (path.name.startswith(".env") and name != ".env.example")):
            raise SystemExit(f"Refusing to package {name}")
        tracked[PREFIX + name] = (mode, blob)

    # Replace the last good ZIP only after every file in the candidate is verified.
    with TemporaryDirectory(dir=ROOT) as work:
        target = Path(work) / "candidate.zip"
        git("archive", "--format=zip", "--prefix=" + PREFIX, "-o", str(target), revision)
        with ZipFile(target) as archive:
            files = [f for f in archive.infolist() if not f.is_dir()]
            if len(files) != len(tracked) or {f.filename for f in files} != tracked.keys():
                raise SystemExit("Archive file list differs from the Git tree.")
            for item in files:
                mode, blob = tracked[item.filename]
                executable = bool((item.external_attr >> 16) & 0o111)
                if executable != (mode == "100755") or archive.read(item) != git("cat-file", "blob", blob):
                    raise SystemExit(f"Content or mode mismatch for {item.filename}")
        target.replace(OUTPUT)
    print(f"Verified {len(tracked)} files from {revision}")
    print(sha256(OUTPUT.read_bytes()).hexdigest(), OUTPUT.name)


if __name__ == "__main__":
    package()
