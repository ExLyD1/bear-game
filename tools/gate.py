#!/usr/bin/env python3
"""Bear Camp quality gate. The judge of "done". Do not weaken it to make work pass (SPEC.md 2.4).

  python3 tools/gate.py fast     import + all tests. Run before every feature commit.
  python3 tools/gate.py phase    fast + bot reports + screenshots. Run at the end of a phase.
  python3 tools/gate.py final    everything, including a fresh APK. Exit code 0 means the game is finished.

Needs only Python 3.9+. Set GODOT to use another Godot binary."""
import json, os, re, subprocess, sys, time, zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "godot")
APK = ROOT / "dist" / "bear-camp.apk"
FLOOR = ROOT / "tools" / "min_tests.txt"
FAILS = []

def report(ok, name, detail=""):
    print(("PASS  " if ok else "FAIL  ") + name + (("  -> " + str(detail)) if detail != "" else ""), flush=True)
    if not ok:
        FAILS.append(name)
    return ok

def run(args, timeout=900):
    try:
        p = subprocess.run(args, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
        return p.returncode, re.sub(r"\x1b\[[0-9;]*m", "", p.stdout.decode("utf-8", "replace"))
    except FileNotFoundError:
        return 127, "not found: " + args[0]
    except subprocess.TimeoutExpired as e:
        return 124, "timed out after %ss\n%s" % (timeout, (e.stdout or b"").decode("utf-8", "replace")[-2000:])

def godot(*args, **kw):
    return run([GODOT, "--headless", "--path", "."] + list(args), **kw)

def check_import():
    code, out = godot("--import")
    bad = [l for l in out.splitlines() if re.search(r"SCRIPT ERROR|Parse Error|Failed loading resource|Failed to load script", l)]
    report(code == 0 and not bad, "import is clean", "" if code == 0 and not bad else (bad[:5] or out[-500:]))

def check_tests(level):
    # gdUnit4 can exit 0 with "No test cases found" when a test file does not parse, so count the tests.
    _, out = godot("-s", "addons/gdUnit4/bin/GdUnitCmdTool.gd", "--add", "tests/", "--ignoreHeadlessMode")
    m = re.findall(r"Overall Summary:\s*(\d+) test cases \| (\d+) errors \| (\d+) failures.*?(\d+) skipped \| (\d+) orphans", out)
    if not m:
        report(False, "tests ran", out[-1500:]); return
    n, errors, failures, skipped, orphans = map(int, m[-1])
    report("Parse Error" not in out, "every test file parses")
    report(errors == failures == skipped == orphans == 0, "tests pass", "%d tests, %d errors, %d failures, %d skipped, %d orphans" % (n, errors, failures, skipped, orphans))
    floor = int(FLOOR.read_text()) if FLOOR.exists() else 0
    if report(n >= floor, "test count did not drop", "%d now, floor %d" % (n, floor)) and level != "final" and not FAILS and n > floor:
        FLOOR.write_text("%d\n" % n)

def progress():
    text = (ROOT / "PROGRESS.md").read_text()
    return re.findall(r"^- \[([ x])\] (F\d+\.\d+)\b", text, re.M)

def check_feature_commits():
    items = progress()
    _, log = run(["git", "log", "--format=%s"])
    missing = [f for mark, f in items if mark == "x" and "[" + f + "]" not in log]
    report(not missing, "every finished feature has its own commit", missing or "")
    return items

def check_bot(full):
    limits = {
        "first_kill_s": (0, 12), "first_purchase_s": (0, 60), "trip_median_s": (12, 45),
        "longest_purchase_gap_s": (0, 420), "stuck_events": (0, 0), "script_errors": (0, 0)}
    if full:
        limits["all_pads_minutes"] = (45, 100)
    seeds = sorted((ROOT / "reports" / "bot").glob("full_*.json" if full else "*.json"))
    report(len(seeds) >= (3 if full else 1), "bot reports exist", "%d found" % len(seeds))
    newest_code = max((p.stat().st_mtime for d in ("src", "scenes") for p in (ROOT / d).rglob("*") if p.suffix in (".gd", ".tscn")), default=0)
    for p in seeds:
        d = json.loads(p.read_text())
        bad = ["%s=%s not in %s" % (k, d.get(k), v) for k, v in limits.items() if not isinstance(d.get(k), (int, float)) or not v[0] <= d[k] <= v[1]]
        if full and p.stat().st_mtime < newest_code:
            bad.append("older than the code, run the bot again")
        report(not bad, "bot " + p.stem, bad or "")

def check_shots():
    shots = list((ROOT / "reports" / "shots").glob("*.png"))
    report(len(shots) >= 1, "screenshots exist", "%d found" % len(shots))
    stats = ROOT / "reports" / "shots" / "stats.json"
    if report(stats.exists(), "screenshot statistics exist"):
        bad = ["%s %s" % (k, v) for k, v in json.loads(stats.read_text()).items() if v.get("clipped", 1) > 0.03 or v.get("dark", 1) > 0.30 or v.get("colors", 0) < 40]
        report(not bad, "screenshots are not blown out, black or empty", bad[:5] or "")

def check_apk():
    APK.parent.mkdir(exist_ok=True)
    started = time.time()
    code, out = godot("--export-debug", "Android", str(APK.relative_to(ROOT)), timeout=1800)
    fresh = APK.exists() and APK.stat().st_mtime >= started - 2
    if not report(code == 0 and fresh, "APK exports", "" if code == 0 and fresh else out[-1500:]):
        return
    names = zipfile.ZipFile(APK).namelist()
    report("lib/arm64-v8a/libgodot_android.so" in names, "APK runs on 64-bit ARM phones")
    leaked = [n for n in names if re.match(r"assets/(tests|tools|docs|reports|prompts|\.toolchain|addons/gdUnit4)/", n)]
    report(not leaked, "no development files inside the APK", leaked[:5] or "")
    size = APK.stat().st_size / 1e6
    report(size < 120, "APK is under 120 MB", "%.0f MB" % size)
    signers = sorted((ROOT / ".toolchain" / "android-sdk" / "build-tools").glob("*/apksigner")) if (ROOT / ".toolchain").exists() else []
    if report(bool(signers), "apksigner found in .toolchain"):
        code, out = run([str(signers[-1]), "verify", str(APK)])
        report(code == 0, "APK signature is valid", "" if code == 0 else out[-400:])

def check_reviews():
    for who in ("design", "visual", "performance", "code"):
        p = ROOT / "reports" / "reviews" / (who + ".md")
        ok = p.exists() and re.search(r"^VERDICT: PASS$", p.read_text(), re.M)
        report(bool(ok), "independent %s review passed" % who)

def main():
    level = sys.argv[1] if len(sys.argv) > 1 else "fast"
    if level not in ("fast", "phase", "final"):
        sys.exit(__doc__)
    check_import(); check_tests(level)
    items = check_feature_commits()
    if level != "fast":
        check_bot(full=level == "final"); check_shots()
    if level == "final":
        left = [f for mark, f in items if mark == " "]
        report(bool(items) and not left, "every feature in PROGRESS.md is finished", left[:10] or "")
        check_reviews(); check_apk()
        _, dirty = run(["git", "status", "--porcelain"])
        report(not dirty.strip(), "everything is committed", dirty[:400])
    print("\nGATE %s: %s" % (level, "PASS" if not FAILS else "FAIL (%d)" % len(FAILS)))
    sys.exit(1 if FAILS else 0)

main()
