#!/usr/bin/env python
"""Resolve the pinned Windows runtime for Ripresa.

The runtime is described by tools/runtime.json: every file it needs, with its
size and sha256, plus the two archives it comes from (a pinned LOVE 12 runtime
release asset and the upstream gucci-mania release, which carries the
game-specific native libraries). Nothing here knows about a particular machine:
the cache lives in %LOCALAPPDATA%\\Ripresa\\runtime or wherever RIPERSA_CACHE
points, and every file is hash-checked before use.

Usage:
    python tools/fetch-runtime.py                 # ensure the cache, print its path
    python tools/fetch-runtime.py --verify DIR    # check an existing directory
    python tools/fetch-runtime.py --import DIR    # seed the cache from a directory
    python tools/fetch-runtime.py --print-dir     # print the expected cache path
    python tools/fetch-runtime.py --offline       # never download; verify only

Exit codes: 0 ok, 1 runtime missing/invalid, 2 usage or I/O error.
"""

import argparse
import hashlib
import json
import os
import shutil
import sys
import urllib.request
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
MANIFEST = os.path.join(HERE, "runtime.json")


def load_manifest():
    with open(MANIFEST, encoding="utf-8") as f:
        return json.load(f)


def cache_root():
    env = os.environ.get("RIPERSA_CACHE")
    if env:
        return os.path.abspath(env)
    base = os.environ.get("LOCALAPPDATA") or os.path.expanduser("~/.cache")
    return os.path.join(base, "Ripresa", "runtime")


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def verify(directory, manifest):
    """Return (missing, mismatched, ok) lists relative to the manifest."""
    missing, mismatched, ok = [], [], []
    for entry in manifest["files"]:
        path = os.path.join(directory, entry["path"])
        if not os.path.isfile(path):
            missing.append(entry["path"])
            continue
        if os.path.getsize(path) != entry["size"] or sha256_file(path) != entry["sha256"]:
            mismatched.append(entry["path"])
        else:
            ok.append(entry["path"])
    return missing, mismatched, ok


def report(directory, manifest):
    missing, mismatched, ok = verify(directory, manifest)
    if not missing and not mismatched:
        return True
    print("runtime %s: %d/%d files valid" % (directory, len(ok), len(manifest["files"])), file=sys.stderr)
    for name in missing[:10]:
        print("  missing   %s" % name, file=sys.stderr)
    for name in mismatched[:10]:
        print("  mismatch  %s" % name, file=sys.stderr)
    if len(missing) + len(mismatched) > 20:
        print("  ...", file=sys.stderr)
    return False


def download(url, dest, sha256):
    if os.path.isfile(dest) and sha256_file(dest) == sha256:
        print("cached %s" % os.path.basename(dest), file=sys.stderr)
        return
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    tmp = dest + ".part"
    print("downloading %s" % url, file=sys.stderr)
    with urllib.request.urlopen(url) as response, open(tmp, "wb") as out:
        total = int(response.headers.get("content-length") or 0)
        done = 0
        step = 5 << 20
        mark = 0
        while True:
            chunk = response.read(1 << 20)
            if not chunk:
                break
            out.write(chunk)
            done += len(chunk)
            if done - mark >= step:
                mark = done
                if total:
                    print("  %.1f / %.1f MB" % (done / 1e6, total / 1e6), file=sys.stderr)
                else:
                    print("  %.1f MB" % (done / 1e6), file=sys.stderr)
    got = sha256_file(tmp)
    if got != sha256:
        os.remove(tmp)
        raise SystemExit("sha256 mismatch for %s\n  expected %s\n  got      %s" % (url, sha256, got))
    os.replace(tmp, dest)


def extract(kind, archive, prefix, directory, manifest):
    wanted = {entry["path"] for entry in manifest["files"]}
    written = 0
    with zipfile.ZipFile(archive) as z:
        for info in z.infolist():
            if info.is_dir():
                continue
            name = os.path.basename(info.filename)
            if name not in wanted:
                continue
            if kind == "zip-members":
                if not info.filename.startswith(prefix):
                    continue
            elif kind != "zip-flat":
                raise SystemExit("unknown source kind: %s" % kind)
            os.makedirs(directory, exist_ok=True)
            target = os.path.join(directory, name)
            with z.open(info) as src, open(target, "wb") as dst:
                shutil.copyfileobj(src, dst)
            written += 1
    print("extracted %d files from %s" % (written, os.path.basename(archive)), file=sys.stderr)


def ensure(manifest, allow_download):
    directory = os.path.join(cache_root(), manifest["version"])
    if report(directory, manifest):
        return directory
    if not allow_download:
        raise SystemExit(2)
    sources = manifest.get("sources") or {}
    downloads = os.path.join(cache_root(), "downloads")
    # Upstream first: its bin/win64 contains an older LÖVE, and the pinned
    # LÖVE 12 archive must win the files they share.
    for key in ("upstream", "love12"):
        source = sources.get(key)
        if not source:
            continue
        url, sha = source["url"], source["sha256"]
        archive = os.path.join(downloads, os.path.basename(url))
        download(url, archive, sha)
        extract(source["kind"], archive, source.get("prefix", ""), directory, manifest)
    if not report(directory, manifest):
        raise SystemExit("runtime incomplete; see the lines above")
    return directory


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--verify", metavar="DIR")
    parser.add_argument("--import", dest="import_dir", metavar="DIR")
    parser.add_argument("--print-dir", action="store_true")
    parser.add_argument("--offline", action="store_true")
    parser.add_argument("--ensure", action="store_true", help="download and verify, print the path")
    args = parser.parse_args()

    manifest = load_manifest()
    directory = os.path.join(cache_root(), manifest["version"])

    if args.print_dir:
        print(directory)
        return 0

    if args.verify:
        return 0 if report(os.path.abspath(args.verify), manifest) else 1

    if args.import_dir:
        source = os.path.abspath(args.import_dir)
        missing, mismatched, _ = verify(source, manifest)
        if missing or mismatched:
            print("cannot import: %s does not match the manifest" % source, file=sys.stderr)
            for name in (missing + mismatched)[:10]:
                print("  %s" % name, file=sys.stderr)
            return 1
        os.makedirs(directory, exist_ok=True)
        for entry in manifest["files"]:
            shutil.copy2(os.path.join(source, entry["path"]), os.path.join(directory, entry["path"]))
        print("imported %d files into %s" % (len(manifest["files"]), directory), file=sys.stderr)
        print(directory)
        return 0

    try:
        resolved = ensure(manifest, allow_download=not args.offline)
    except SystemExit as err:
        return 2 if str(err) == "2" else 1
    print(resolved)
    return 0


if __name__ == "__main__":
    sys.exit(main())
