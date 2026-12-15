#!/usr/bin/env python3
"""Type-check each generated legal-text module against the Lean source-record type."""
import argparse
import concurrent.futures
import os
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def check(path):
    proc = subprocess.run(["lake", "env", "lean", str(path.relative_to(ROOT))], cwd=ROOT,
        capture_output=True, text=True)
    if proc.returncode:
        raise RuntimeError(f"{path.name}\n{proc.stdout}{proc.stderr}")
    return path.stem


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--jobs", type=int, default=min(4, os.cpu_count() or 1))
    args = parser.parse_args()
    paths = sorted((ROOT / "ColoradoLaw" / "Published").glob("*.lean"))
    if not any(path.stem not in {"ClauseCorpus", "PriorSessions"} for path in paths):
        raise SystemExit("No publication text modules. Use the full archive or run scripts/verify_checkpoint.py.")
    subprocess.run(["lake", "build", "ColoradoLaw.Corpus"], cwd=ROOT, check=True)
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as runner:
        for module in runner.map(check, paths):
            print(f"Checked {module}", flush=True)
    print(f"Lean type-checked {len(paths)} published-text modules.")


if __name__ == "__main__":
    main()
