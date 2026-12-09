#!/bin/bash
#
# Copyright 2025 Adobe
# Based on check-test-setup.sh from the SPM migration skill templates
#
# Local guard for the SPM-only test setup. Run via `make check-test-setup`.
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
cd "$ROOT"
PBXPROJ="TestApps/AEPAnalyticsSPMTests/AEPAnalyticsSPMTests.xcodeproj/project.pbxproj"
FAILED=0
fail() { echo "error: $*"; FAILED=1; }

echo "== 1. Package.swift must not reference test utilities"
DUMP="$(swift package dump-package)"
if echo "$DUMP" | grep -qiE 'testutils|"Mocks"|AEP[A-Za-z]*Mocks'; then
  fail "Package.swift references AEPTestUtils or mock targets"
fi
TEST_TARGETS="$(echo "$DUMP" | python3 -c 'import json,sys; print(" ".join(t["name"] for t in json.load(sys.stdin)["targets"] if t["type"] == "test"))')"
[ -n "$TEST_TARGETS" ] && fail "Package.swift declares test targets: $TEST_TARGETS (tests live in the SPM test project)"
PRODUCTS="$(echo "$DUMP" | python3 -c 'import json,sys; print(" ".join(sorted(p["name"] for p in json.load(sys.stdin)["products"])))')"
if [ "$PRODUCTS" != "AEPAnalytics" ]; then
  fail "unexpected products: $PRODUCTS"
fi
for leftover in AEPAnalytics.podspec; do
  [ -e "$leftover" ] && fail "$leftover must not exist"
done

echo "== 2. SDK sources must not import test-only modules"
if grep -rnE '^\s*(@testable\s+)?import\s+(XCTest|AEPTestUtils|AEP[A-Za-z]*Mocks)\b' AEPAnalytics/Sources; then
  fail "SDK sources import a test-only module"
fi

echo "== 3. Every test source is compiled by the SPM test project"
echo "== 4. Framework project (release XCFrameworks) matches Package.swift"
python3 - "$PBXPROJ" <<'EOF' || FAILED=1
import glob, os, plistlib, subprocess, sys
EXTS = (".swift", ".xcprivacy", ".json", ".plist", ".png", ".jpg", ".html", ".js", ".txt")

def load(pbx):
    # old-style plists: ask plutil for XML, parse that
    xml = subprocess.run(["plutil", "-convert", "xml1", "-o", "-", pbx],
                         check=True, capture_output=True).stdout
    return plistlib.loads(xml)

def group_index(objs):
    return {k: o for k, o in objs.items()
            if isinstance(o, dict) and o.get("isa") == "PBXGroup"}

def build_location(base, groups, main_gid):
    """group id -> project-relative directory, walking from the main group."""
    loc = {}
    def walk(gid, prefix):
        g = groups.get(gid)
        if not isinstance(g, dict):
            return
        tree = g.get("sourceTree", "")
        p = g.get("path")
        if tree == "<group>":
            newprefix = os.path.join(prefix, p) if p else prefix
        else:
            newprefix = p
        loc[gid] = newprefix
        for c in g.get("children", []):
            if c in groups:
                walk(c, newprefix)
    walk(main_gid, base)
    return loc

def resolve_file(objs, groups, loc, ref):
    o = objs.get(ref)
    if not isinstance(o, dict):
        return None
    path = o.get("path")
    if not path or o.get("sourceTree") != "<group>":
        return None
    parent = None
    for gid, g in groups.items():
        if ref in g.get("children", []):
            parent = gid
            break
    if parent is None:
        return None
    # loc already carries base (the walk starts from it)
    return os.path.normpath(os.path.join(loc.get(parent, ""), path))

def target_files(objs, t):
    names = set()
    for ph in t.get("buildPhases", []):
        o = objs.get(ph)
        if isinstance(o, dict) and o.get("isa") in ("PBXSourcesBuildPhase", "PBXResourcesBuildPhase"):
            for bf in o.get("files", []):
                fr = objs.get(bf, {}).get("fileRef")
                if fr:
                    names.add(fr)
    return names

def check_test_project():
    base = "TestApps/AEPAnalyticsSPMTests"
    main = load(sys.argv[1])
    objs = main["objects"]
    groups = group_index(objs)
    proj = objs[main["rootObject"]]
    loc = build_location(base, groups, proj["mainGroup"])
    members, explicit = set(), {}
    for t in proj.get("targets", []):
        for fr in target_files(objs, objs[t]):
            fp = resolve_file(objs, groups, loc, fr)
            if fp and fp.lower().endswith(EXTS):
                members.add(os.path.normpath(fp))
                explicit[fr] = os.path.normpath(fp)
    expected = set(glob.glob("AEPAnalytics/Tests/**/*.swift", recursive=True))
    bad = 0
    for f in sorted(expected - members):
        print("error: not in test project:", f); bad = 1
    for f in sorted(m for m in explicit.values() if not os.path.exists(m)):
        print("error: test project references missing file:", f); bad = 1
    print("checked %d test sources, %d compiled by test targets" % (len(expected), len(members)))
    return bad

def check_framework_project():
    main = load("AEPAnalytics.xcodeproj/project.pbxproj")
    objs = main["objects"]
    groups = group_index(objs)
    proj = objs[main["rootObject"]]
    loc = build_location("", groups, proj["mainGroup"])
    plc = objs[proj["buildConfigurationList"]]
    def setting(cfg, key):
        o = objs[cfg]
        if key in o.get("buildSettings", {}):
            return o["buildSettings"][key]
        for pc in plc.get("buildConfigurations", []):
            if objs[pc].get("name") == o.get("name"):
                return objs[pc].get("buildSettings", {}).get(key)
        return None
    bad = 0
    for t in proj.get("targets", []):
        to = objs[t]
        name = to.get("productName") or to.get("name")
        compiled = set()
        for fr in target_files(objs, to):
            fp = resolve_file(objs, groups, loc, fr)
            if fp and fp.lower().endswith(EXTS):
                compiled.add(os.path.normpath(fp))
        expected = set(glob.glob(name + "/Sources/**/*.swift", recursive=True)
                       + glob.glob(name + "/Sources/**/*.xcprivacy", recursive=True))
        for f in sorted(expected - compiled):
            print("error: %s target is missing %s" % (name, f)); bad = 1
        for f in sorted(compiled - expected):
            print("error: %s target builds %s, which SwiftPM does not" % (name, f)); bad = 1
        for c in objs[to["buildConfigurationList"]]["buildConfigurations"]:
            for key, want in (("IPHONEOS_DEPLOYMENT_TARGET", "15.0"), ("TVOS_DEPLOYMENT_TARGET", "15.0")):
                have = setting(c, key)
                if have != want:
                    print("error: %s %s %s is %s, Package.swift requires %s" % (name, objs[c]["name"], key, have, want)); bad = 1
        print("%s: %d files in sync" % (name, len(expected)))
    return bad

sys.exit(check_test_project() | check_framework_project())
EOF

if [ "$FAILED" -ne 0 ]; then
  echo "check-test-setup: FAILED"
  exit 1
fi
echo "check-test-setup: OK"
