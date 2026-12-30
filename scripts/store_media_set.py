#!/usr/bin/env python3
"""Run app_store_media.py for every device and language of one dated set.

Usage: store_media_set.py plan|upload VERSION ASSETS_DIR
Folders: ASSETS/<lang> is iPhone, ASSETS/<lang>-ipad is iPad. Each job keeps
its own journal in .build/asc-media, so an interrupted upload can be rerun.
"""
import hashlib, json, os, struct, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
APP = "6760613210"
LOCALES = {"ja": "ja", "en": "en-US", "ko": "ko", "zh-Hans": "zh-Hans", "zh-Hant": "zh-Hant"}
DEVICES = {"iphone": ("", "IPHONE_DYNAMIC_ISLAND_LARGE_DISPLAY", 886, 1920), "ipad": ("-ipad", "IPAD_13_DISPLAY", 1200, 1600)}


def run(job):
    command, version, assets, device, lang = job
    suffix, display, width, height = DEVICES[device]
    locale, source, name = LOCALES[lang], assets / (lang + suffix), f"{version}-{device}-{lang}"
    work = ROOT / ".build/asc-media" / name
    work.mkdir(parents=True, exist_ok=True)
    link = work / locale
    if not link.is_symlink():
        link.symlink_to(source, target_is_directory=True)
    video = source / f"preview-{lang}-{device}.mp4"
    # Every preview comes from render_video_all.swift: 676 frames at 30 fps with a silent stereo track.
    manifest = work / "manifest.json"
    manifest.write_text(json.dumps({"outputs": [{"file": video.name, "sha256": hashlib.sha256(video.read_bytes()).hexdigest(),
        "metadata": {"width": width, "height": height, "fps": 30, "duration": 676 / 30, "audioTracks": 1}}]}))
    shots = [p.name for p in sorted(source.glob("0*.png"))]
    # Apple allows ten screenshots including the old ones, so the first pass
    # swaps in four and removes the old set; the second pass adds the rest.
    for part, names in (("first", shots[:4]), ("all", shots)):
        result = one_pass(command, version, work, locale, names, video, manifest, display, part)
        if result.returncode or command == "plan":
            break
    return name, result.returncode, "" if result.returncode == 0 else result.stderr[-600:]


def one_pass(command, version, work, locale, names, video, manifest, display, part):
    return subprocess.run([sys.executable, str(ROOT / "scripts/app_store_media.py"), command, "--app-id", APP, "--version", version,
        "--config", str(ROOT / ".asc-private/config.json"), "--assets", str(work), "--locales", locale, "--screenshots", ",".join(names),
        "--preview", str(video), "--preview-locale", locale, "--video-manifest", str(manifest), "--display-class", display,
        "--state", str(work / f"state-{part}.json"), "--receipt", str(work / f"{command}-{part}.json")] + (["--execute"] if command == "upload" else []),
        capture_output=True, text=True)


if __name__ == "__main__":
    command, version, assets = sys.argv[1], sys.argv[2], Path(sys.argv[3]).resolve()
    if command not in ("plan", "upload"):
        sys.exit(__doc__)
    jobs = [(command, version, assets, device, lang) for device in DEVICES for lang in LOCALES]
    with ThreadPoolExecutor(3) as pool:
        results = list(pool.map(run, jobs))
    for name, code, error in results:
        print(name, "ok" if code == 0 else f"FAILED {error}", flush=True)
    sys.exit(any(code for _, code, _ in results))
