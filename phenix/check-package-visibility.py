#!/usr/bin/env python3
"""Refuse to publish licensed software to a non-private GHCR package."""
import json
import os
import urllib.error
import urllib.request
import urllib.parse

owner = os.environ["GITHUB_REPOSITORY_OWNER"]
name = urllib.parse.quote(os.environ.get("TOOL_NAME", "phenix-cpu"), safe="")
request = urllib.request.Request(
    f"https://api.github.com/users/{owner}/packages/container/{name}",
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
    if error.code == 404:
        raise SystemExit("Refusing publication: destination package is missing or inaccessible; verified private visibility is required.") from None
    raise
if package["visibility"] != "private":
    raise SystemExit(f"Refusing publication: Phenix package visibility is {package['visibility']!r}, not private.")
print("Verified: Phenix package is private.")
