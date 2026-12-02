#!/usr/bin/env python3
"""Download the pinned licensed installer; credentials are never saved."""
import getpass
import hashlib
import os
from pathlib import Path
import shutil
import urllib.request

FILENAME = "Phenix-2.3-6249-Linux-x86_64.sh"
URL = (
    "https://phenix-online.org/download/phenix/release/"
    "send_octet_stream.cgi?version=2.3-6249&file=" + FILENAME
)


def main():
    root = Path(__file__).resolve().parent
    checksum = (root / "installer.sha256").read_text().split()[0]
    destination = root / "installer"
    destination.mkdir(mode=0o700, exist_ok=True)
    target = destination / FILENAME
    if target.exists():
        raise SystemExit(f"Already exists: {target}; verify it before re-downloading.")
    if shutil.disk_usage(destination).free < 6 * 1024**3:
        raise SystemExit("Allow at least 6 GiB free for the download alone.")
    username = os.environ.get("PHENIX_DOWNLOAD_USER") or input("Phenix username: ")
    password = os.environ.get("PHENIX_DOWNLOAD_PASSWORD") or getpass.getpass("Phenix password: ")
    manager = urllib.request.HTTPPasswordMgrWithDefaultRealm()
    manager.add_password(None, "https://phenix-online.org/", username, password)
    opener = urllib.request.build_opener(urllib.request.HTTPBasicAuthHandler(manager))
    request = urllib.request.Request(URL, headers={"User-Agent": "Mozilla/5.0"})
    partial = target.with_suffix(".sh.partial")
    digest = hashlib.sha256()
    # Exclusive creation retains any existing partial for inspection.
    with partial.open("xb") as output:
        os.chmod(partial, 0o600)
        with opener.open(request, timeout=60) as response:
            while chunk := response.read(4 * 1024**2):
                output.write(chunk)
                digest.update(chunk)
    if digest.hexdigest() != checksum:
        raise RuntimeError("Installer SHA256 mismatch; refusing to use this download.")
    partial.rename(target)
    (destination / "SHA256SUMS").write_text(f"{checksum}  {FILENAME}\n")
    print(f"Downloaded and verified: {target}")


if __name__ == "__main__":
    main()
