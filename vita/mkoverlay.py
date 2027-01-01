#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
# Write a case-insensitive clang VFS overlay for header folders.
# usage: mkoverlay.py <out.yaml> <dir>...
import json, os, sys
def walk(p):
    out = []
    for n in sorted(os.listdir(p)):
        f = os.path.join(p, n)
        if os.path.isdir(f):
            out.append({"name": n, "type": "directory", "contents": walk(f)})
        else:
            out.append({"name": n, "type": "file", "external-contents": f})
    return out
roots = [os.path.abspath(d) for d in sys.argv[2:]]
with open(sys.argv[1], "w") as f:
    json.dump({"version": 0, "case-sensitive": "false",
               "roots": [{"name": r, "type": "directory", "contents": walk(r)} for r in roots]}, f)
