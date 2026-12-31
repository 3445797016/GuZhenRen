"""Run from a locally imported Linux project, with no host network changes."""
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from verify_offline_qa import check, check_chapter


def verify_namespace(parent, current, devices, routes):
    names = [line.split(":")[0].strip() for line in devices.splitlines()[2:] if line.strip()]
    if not current or current == parent or names != ["lo"] or len(routes.strip().splitlines()) != 1:
        raise RuntimeError("Expected a new loopback-only namespace without IPv4 routes")


def inside(parent, report, project, godot):
    verify_namespace(parent, os.readlink("/proc/self/ns/net"),
                     Path("/proc/net/dev").read_text(), Path("/proc/net/route").read_text())
    version = subprocess.check_output([godot, "--version"], text=True).strip()
    (report / "version.txt").write_text(version)
    if not version.startswith("4.8."):
        raise RuntimeError("Expected Godot 4.8")
    command = ["xvfb-run", "-a", "-s", "-screen 0 1280x720x24 -nolisten tcp",
               godot, "--path", project, "--display-driver", "x11", "--audio-driver", "Dummy",
               "--rendering-method", "gl_compatibility", "--rendering-driver", "opengl3",
               "--resolution", "1280x720", "--log-file", report / "engine.log",
               "--script", "res://tests/volume_walkthrough.gd"]
    code = subprocess.call(command, stdin=subprocess.DEVNULL)
    (report / "exitcode.txt").write_text(str(code), encoding="ascii")
    return code


def run():
    if sys.platform != "linux" or os.getuid() == 0:
        raise SystemExit("Requires an ordinary Linux user. Engine not launched.")
    for name in ("unshare", "godot", "xvfb-run", "Xvfb", "xauth"):
        if not shutil.which(name):
            raise SystemExit(f"Missing local dependency: {name}")
    project = Path(__file__).resolve().parents[1]
    if not (project / ".godot/global_script_class_cache.cfg").is_file():
        raise SystemExit("Missing Godot imports")
    report = Path(tempfile.mkdtemp(prefix="gu199-")).resolve()
    print(report, flush=True)
    with tempfile.TemporaryDirectory() as home:
        env = dict(PATH=os.environ["PATH"], HOME=home, XDG_RUNTIME_DIR=home,
                   LIBGL_ALWAYS_SOFTWARE="1", LANG="C.UTF-8", GU_VOLUME_QA=str(report / "frames"))
        args = ["unshare", "--user", "--map-current-user", "--net", "--",
                sys.executable, Path(__file__).resolve(), "--inside", os.readlink("/proc/self/ns/net"),
                report, project, shutil.which("godot")]
        with subprocess.Popen(args, stdout=subprocess.PIPE, text=True, errors="replace",
                              env=env, stdin=subprocess.DEVNULL) as process:
            expected = 1
            failure = None
            for line in process.stdout:
                print(line, end="", flush=True)
                if line.startswith("PASS ") and failure is None:
                    try:
                        if line.strip() != f"PASS {expected}" or expected > 199:
                            raise ValueError("Unexpected chapter order")
                        check_chapter(report, expected)
                        expected += 1
                    except Exception as error:
                        failure = f"Chapter {expected}: {error}"
                        print(failure, file=sys.stderr, flush=True)
            if process.wait() or failure or expected != 200:
                raise SystemExit(failure or f"Stopped after {expected - 1} verified chapters")
    check(report)
    print("Verified 199 checkpoints and 398 frames")


if __name__ == "__main__":
    if sys.argv[1:2] == ["--inside"]:
        sys.exit(inside(sys.argv[2], Path(sys.argv[3]), Path(sys.argv[4]), sys.argv[5]))
    run()
