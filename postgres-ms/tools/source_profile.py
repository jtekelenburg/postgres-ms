#!/usr/bin/env python3
"""Verify pinned git sources or fetch/check the matching release bundle."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
import urllib.request

ROOT = Path(__file__).resolve().parents[1]


def load_lock():
    return json.loads((ROOT / "source-lock.json").read_text(encoding="utf-8"))


def verify_sources(root: Path, lock: dict, include_optional: bool = False) -> None:
    sources = lock["sources"] + (lock.get("optional_sources", []) if include_optional else [])
    for source in sources:
        path = root / source["path"]
        if not (path / ".git").exists():
            raise ValueError(f"{path} is not initialized; run git submodule update --init")
        head = subprocess.check_output(
            ["git", "-C", str(path), "rev-parse", "HEAD"], text=True
        ).strip()
        if head != source["commit"]:
            raise ValueError(f"{path}: expected {source['commit']}, got {head}")
        for required in source["required"]:
            if not (path / required).is_file():
                raise ValueError(f"{path}: missing {required}")
        # Ignore untracked build products, but reject modifications of tracked source.
        for args in (["diff", "--quiet"], ["diff", "--cached", "--quiet"]):
            if subprocess.run(["git", "-C", str(path), *args]).returncode:
                raise ValueError(f"{path}: tracked source has local modifications")
        print(f"Verified {source['path']} at {head}")


def verify_bundle(path: Path, spec: dict) -> None:
    if path.stat().st_size != spec["size"]:
        raise ValueError(f"unexpected bundle size for {path}")
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    if digest.hexdigest() != spec["sha256"]:
        raise ValueError(f"SHA-256 mismatch for {path}")


def fetch_bundle(directory: Path, spec: dict) -> Path:
    directory.mkdir(parents=True, exist_ok=True)
    target = directory / spec["filename"]
    if target.exists():
        verify_bundle(target, spec)
        return target
    # Download to a temporary file in the same directory; never install
    # or extract an archive. Do not overwrite a mismatched existing file.
    tmp = None
    try:
        with tempfile.NamedTemporaryFile(dir=directory, delete=False) as output:
            tmp = Path(output.name)
            with urllib.request.urlopen(spec["url"], timeout=60) as response:
                count = 0
                while block := response.read(1024 * 1024):
                    count += len(block)
                    if count > spec["size"]:
                        raise ValueError("download exceeds locked size")
                    output.write(block)
        verify_bundle(tmp, spec)
        # Hard-link creates target only if it does not already exist.
        os.link(tmp, target)
        return target
    finally:
        if tmp is not None:
            tmp.unlink(missing_ok=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    verify_sources_parser = sub.add_parser("verify")
    verify_sources_parser.add_argument("--all", action="store_true", help="also verify optional tools")
    verify = sub.add_parser("verify-bundle")
    verify.add_argument("file", type=Path)
    fetch = sub.add_parser("fetch-bundle")
    fetch.add_argument("directory", type=Path)
    args = parser.parse_args()
    lock = load_lock()
    try:
        if args.command == "verify":
            verify_sources(ROOT, lock, args.all)
        elif args.command == "verify-bundle":
            verify_bundle(args.file, lock["bundle"])
            print(f"Verified {args.file}")
        else:
            print(f"Verified {fetch_bundle(args.directory, lock['bundle'])}")
    except (OSError, ValueError, subprocess.CalledProcessError) as exc:
        parser.exit(1, f"Source verification failed: {exc}\n")


if __name__ == "__main__":
    main()
