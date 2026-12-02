#!/usr/bin/env python3
"""Refuse to publish licensed software to a non-private GHCR package."""
import json
import os
import sys
import urllib.error
import urllib.request

owner = os.environ["GITHUB_REPOSITORY_OWNER"]
request = urllib.request.Request(
    f"https://api.github.com/users/{owner}/packages/container/phenix",
    headers={
        "Authorization": f"Bearer {os.environ['GH_TOKEN']}",
        "Accept": "application/vnd.github+json",
        "X-GitHub-Api-Version": "2022-11-28",
    },
)
try:
    with urllib.request.urlopen(request, timeout=30) as response:
        package = json.load(response)
except urllib.error.HTTPError as error:
    if error.code == 404 and sys.argv[1:] == ["--allow-missing"]:
        print("No accessible existing package; first publication defaults to private.")
        sys.exit(0)
    raise
if package["visibility"] != "private":
    raise SystemExit("Refusing publication: Phenix package is not private.")
print("Verified: Phenix package is private.")
