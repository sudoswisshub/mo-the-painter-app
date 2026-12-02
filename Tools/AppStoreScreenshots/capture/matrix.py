#!/usr/bin/env python3
"""matrix.py [lang ...]: capture every language (default: all the app is translated into) on all three devices.

The devices run side by side; each works through the languages in turn, one minute each.
A run that fails is tried again twice. Finished runs are skipped, so it can be stopped and started again.
"""
import json
import sys
import threading
import time

import run

LANGS = sys.argv[1:] or sorted({l for v in json.loads((run.ROOT / "ColorBuddySwift" / "Localizable.xcstrings").read_text(encoding="utf-8"))["strings"].values()
                                for l in v.get("localizations", {})} - {"en"})


def finished(dev, lang):
    d = run.WORK / "out" / lang / dev
    return (d / "log.txt").exists() and "finished" in (d / "log.txt").read_text() and (d / "04_5.png").exists()


def work(dev):
    for lang in LANGS:
        if finished(dev, lang):
            print(dev, lang, "already done", flush=True)
            continue
        for attempt in range(3):
            if run.capture(dev, lang) and finished(dev, lang):
                break
            print(dev, lang, "retry", attempt + 1, flush=True)
            time.sleep(5)
        else:
            print(dev, lang, "GAVE UP", flush=True)


threads = [threading.Thread(target=work, args=(d,)) for d in ("phone", "pad", "duo")]
[t.start() for t in threads]
[t.join() for t in threads]
print("ALL DONE", flush=True)
