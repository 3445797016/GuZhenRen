"""Prepare a local Windows Sandbox run. Never starts an unisolated engine."""
import argparse
import shutil
import tempfile
from pathlib import Path
from xml.etree import ElementTree as ET


def prepare(project, engine, parent):
    if not engine.is_file() or engine.suffix.lower() != ".exe":
        raise ValueError("Expected a local Godot executable")
    if not (project / ".godot/global_script_class_cache.cfg").is_file() or not any(
        (project / ".godot/imported").glob("*.ctex")
    ):
        raise ValueError("Expected a project with previously imported Godot assets")
    task = Path(tempfile.mkdtemp(prefix="volume199-", dir=parent))
    source = task / "input"
    game = source / "game"
    results = task / "reports"
    results.mkdir()
    game.mkdir(parents=True)
    shutil.copyfile(engine, source / "godot.exe")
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
    root = ET.Element("Configuration")
    for option in ("Networking", "ClipboardRedirection", "AudioInput", "VideoInput", "PrinterRedirection"):
        ET.SubElement(root, option).text = "Disable"
    folders = ET.SubElement(root, "MappedFolders")
    for host, guest, ro in [(source, r"C:\QA", "true"), (results, r"C:\Reports", "false")]:
        folder = ET.SubElement(folders, "MappedFolder")
        for name, value in [("HostFolder", str(host.resolve())), ("SandboxFolder", guest), ("ReadOnly", ro)]:
            ET.SubElement(folder, name).text = value
    logon = ET.SubElement(root, "LogonCommand")
    ET.SubElement(logon, "Command").text = r"powershell.exe -NoProfile -NonInteractive -Command " + '"' + (
        r"$ErrorActionPreference='Stop'; "
        r"if (Get-NetAdapter | Where-Object Status -eq 'Up') { throw 'Network adapter active' }; "
        r"$env:GU_VOLUME_QA='C:\Reports\frames'; "
        r"$p=Start-Process C:\QA\godot.exe -ArgumentList '--path C:\QA\game --resolution 1280x720 "
        r"--rendering-method gl_compatibility --audio-driver Dummy --log-file C:\Reports\engine.log "
        r"--script res://tests/volume_walkthrough.gd' -PassThru -Wait; "
        r"$p.ExitCode | Set-Content C:\Reports\exitcode.txt -Encoding Ascii"
    ) + '"'
    config = task / "volume.wsb"
    ET.ElementTree(root).write(config, encoding="utf-8", xml_declaration=True)
    return config


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("engine", type=Path)
    cli.add_argument("--output", default=Path(tempfile.gettempdir()), type=Path)
    args = cli.parse_args()
    print(prepare(Path(__file__).resolve().parents[1], args.engine, args.output))
