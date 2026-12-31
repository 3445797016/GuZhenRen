"""Run with a trusted local Linux Docker image. No pulls or network fallback."""
import os
import subprocess
import shutil
import sys
import tempfile
from pathlib import Path

from verify_offline_qa import check


def stage(project, game):
    if not (project / ".godot/global_script_class_cache.cfg").is_file() or not any(
        (project / ".godot/imported").glob("*.ctex")
    ):
        raise ValueError("Expected a project with previously imported Godot assets")
    for rel in ["project.godot", ".godot/global_script_class_cache.cfg",
                ".godot/uid_cache.bin", "tests/volume_walkthrough.gd"]:
        (game / rel).parent.mkdir(exist_ok=True, parents=True)
        shutil.copyfile(project / rel, game / rel)
    for rel in ["assets", "core", "data", "scenes", "ui", "autoload", ".godot/imported"]:
        for path in (project / rel).rglob("*"):
            if path.is_symlink() or not path.is_file():
                continue
            path.resolve().relative_to(project.resolve())
            dest = game / path.relative_to(project)
            dest.parent.mkdir(exist_ok=True, parents=True)
            shutil.copyfile(path, dest)

INNER = """
set -eu
test "$(ls /sys/class/net)" = lo
test -z "$(tail -n +2 /proc/net/route)"
mkdir -p "$HOME"
godot --version > /reports/version.txt
grep -q '^4[.]8[.]' /reports/version.txt
code=0
xvfb-run -a -s '-screen 0 1280x720x24 -nolisten tcp' godot \
    --path /game --display-driver x11 --audio-driver Dummy \
    --rendering-method gl_compatibility --rendering-driver opengl3 \
    --resolution 1280x720 --log-file /reports/engine.log \
    --script res://tests/volume_walkthrough.gd || code=$?
echo "$code" > /reports/exitcode.txt
exit "$code"
"""


def command(image, game, reports):
    if not image or image.startswith("-"):
        raise ValueError("Expected local image name")
    endpoint = "npipe:////./pipe/docker_engine" if os.name == "nt" else "unix:///var/run/docker.sock"
    return ["docker", "--host", endpoint, "run", "--rm", "--pull=never",
            "--network=none", "--cap-drop=ALL", "--security-opt=no-new-privileges",
            "--read-only", "--tmpfs", "/tmp:rw,nosuid,nodev,size=1g",
            "--user", "1000:1000" if os.name == "nt" else f"{os.getuid()}:{os.getgid()}",
            "--mount", f"type=bind,src={game},dst=/game,readonly",
            "--mount", f"type=bind,src={reports},dst=/reports",
            "-e", "HOME=/tmp/home", "-e", "LIBGL_ALWAYS_SOFTWARE=1",
            "-e", "GU_VOLUME_QA=/reports/frames", "--entrypoint", "/bin/sh", image, "-c", INNER]


def run(image):
    if not shutil.which("docker"):
        raise SystemExit("No local Docker CLI. Engine not started.")
    project = Path(__file__).resolve().parents[1]
    reports = Path(tempfile.mkdtemp(prefix="volume199-reports-")).resolve()
    print(reports, flush=True)
    with tempfile.TemporaryDirectory() as tmp:
        game = Path(tmp).resolve() / "game"
        stage(project, game)
        env = os.environ.copy()
        for key in ("DOCKER_CONTEXT", "DOCKER_HOST", "DOCKER_TLS_VERIFY", "DOCKER_CERT_PATH"):
            env.pop(key, None)
        env["DOCKER_CONFIG"] = str(Path(tmp) / "config")
        subprocess.run(command(image, game, reports), env=env, check=True)
    check(reports)
    print("199 checkpoints and 398 decoded frames verified")


if __name__ == "__main__":
    run(sys.argv[1])
