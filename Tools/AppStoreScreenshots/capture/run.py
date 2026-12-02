#!/usr/bin/env python3
"""run.py <phone|pad|duo> <lang>: capture one device in one language into $SHOTS_WORK/out/<lang>/<device>/.

Needs, see README.md: $SHOTS_APP (the daytime Release build of Mo), $SHOTS_WORK/sims.json
({"phone": udid, "pad": udid, "duo": udid}) and the UI-test bundle built into $SHOTS_WORK/dd.
"""
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
WORK = Path(os.environ.get("SHOTS_WORK", "/tmp/mo-shots-work"))
BUNDLE = "com.alice.turcanu.ColorBuddySwift"
LOCALE = {"en": "en_US", "ar": "ar_SA", "de": "de_DE", "es": "es_ES", "fr": "fr_FR", "hi": "hi_IN", "id": "id_ID", "it": "it_IT",
          "ja": "ja_JP", "ko": "ko_KR", "nl": "nl_NL", "pl": "pl_PL", "pt-BR": "pt_BR", "ro": "ro_RO", "ru": "ru_RU",
          "tr": "tr_TR", "vi": "vi_VN", "zh-Hans": "zh_CN", "zh-Hant": "zh_TW"}


def capture(dev, lang, frames=12):
    udid = json.loads((WORK / "sims.json").read_text())[dev]
    strings = json.loads((ROOT / "ColorBuddySwift" / "Localizable.xcstrings").read_text(encoding="utf-8"))["strings"]

    def word(key):  # the app's own translation: the test finds buttons by their (localized) labels
        return key if lang == "en" else strings[key]["localizations"][lang]["stringUnit"]["value"]

    subprocess.run([str(HERE / "reset.sh"), udid, dev], check=True)
    art = subprocess.check_output(["xcrun", "simctl", "get_app_container", udid, BUNDLE, "data"]).decode().strip() + "/Library/Application Support/Artworks"
    seed = json.loads((HERE / "seed" / dev / "index.json").read_text())
    cat = next(e for e in seed if e["pageID"] == "cat")
    balloon = next(e for e in seed if e["pageID"] == "hotairballoon")

    def index(newest):  # "Keep Coloring" opens the newest drawing: that is how the test picks which one to open
        a, b = dict(cat), dict(balloon)
        a["updated"], b["updated"] = (817900100.0, 817900000.0) if newest == "cat" else (817900000.0, 817900100.0)
        return json.dumps([a, b], separators=(",", ":"))

    out = WORK / "out" / lang / dev
    shutil.rmtree(out, ignore_errors=True)
    out.mkdir(parents=True)
    cfg = dict(lang=lang, locale=LOCALE[lang], out=str(out), artDir=art, indexCat=index("cat"), indexBalloon=index("balloon"),
               cat=word("Cat"), balloon=word("Hot Air Balloon"), pink=word("Pink"), stripes=word("Stripes"), frames=frames)
    cfg_path = WORK / f"cfg-{dev}-{lang}.json"
    cfg_path.write_text(json.dumps(cfg, ensure_ascii=False))
    (WORK / "res").mkdir(exist_ok=True)
    result = WORK / "res" / f"{lang}-{dev}.xcresult"
    shutil.rmtree(result, ignore_errors=True)
    env = dict(os.environ, SHOTS_CFG=str(cfg_path), TEST_RUNNER_SHOTS_CFG=str(cfg_path))
    r = subprocess.run(["xcodebuild", "test-without-building", "-project", str(WORK / "proj" / "Shots.xcodeproj"), "-scheme", "Shots",
                        "-destination", f"platform=iOS Simulator,id={udid}", "-derivedDataPath", str(WORK / "dd"),
                        "-resultBundlePath", str(result), "-only-testing:ShotsUITests/Shots/testCapture"],
                       env=env, capture_output=True, text=True, cwd=WORK / "proj")
    ok = r.returncode == 0 and "finished" in (out / "log.txt").read_text()
    print(dev, lang, "OK" if ok else "FAILED", *[l.strip() for l in r.stdout.splitlines() if "error:" in l][:2], flush=True)
    return ok


if __name__ == "__main__":
    sys.exit(0 if capture(sys.argv[1], sys.argv[2]) else 1)
