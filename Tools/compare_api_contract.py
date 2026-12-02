#!/usr/bin/env python3
"""Compare the public API of the current sources with the released API contract.

The contract is the module interface of release 1.0.0
(Tests/APIReference/MMDrawerController-1.0.0.swiftinterface.txt). The current API is described
by a .swiftinterface file emitted from Sources/MMDrawerController. Each public declaration is
reduced to a normalized signature, and every contract signature must exist in the current API.

Usage: compare_api_contract.py <contract.txt> <current.swiftinterface>
Exit code 0 when no contract signature is missing.
"""
import re
import sys

DECLARATION_START = re.compile(r"^\s*(?:@[^\n]*?\s)?(?:open|public)\s")
CONTAINER = re.compile(r"\b(?:class|struct|enum|extension)\s+([A-Za-z_][\w.:]*)")
CASE_LINE = re.compile(r"^\s*case\s+(\w+)")
NOISE_PATTERNS = [
    r"@objc(?:\([^)]*\))?",
    r"@preconcurrency",
    r"@_Concurrency::MainActor",
    r"@MainActor",
    r"\bdynamic\b",
    r"@unchecked Sendable",
    r"@nonobjc",
    r"@_Concurrency\.\w+",
    r"\bnonisolated\b",
    r"\bfinal\b",
    r"\b(?:open|public)\s+(?=\w)",
    r"\bconvenience\b",
    r"\brequired\b",
    r"\boverride\b",
    r"\{[^}]*\}",
    r"@escaping",
]
MODULE_PREFIXES = [r"\b\w+::", r"\bUIKit\.", r"\bSwift\.", r"\bFoundation\.", r"\bCoreFoundation\.",
                   r"\bCoreGraphics\.", r"\bMMDrawerController\.(?=MM)", r"\bObjectiveC\."]


def normalize(signature: str) -> str:
    text = signature
    for pattern in NOISE_PATTERNS + MODULE_PREFIXES:
        text = re.sub(pattern, "", text)
    text = re.sub(r"\bstatic let\b", "static var", text)
    text = re.sub(r"^let\b", "var", text.strip())
    text = re.sub(r"\s*=\s*\[\]", "", text)
    text = re.sub(r"\s*=\s*\{\}", "", text)
    text = re.sub(r"\s+", " ", text)
    text = re.sub(r"\s*([(),:<>!?\[\]])\s*", r"\1", text)
    text = text.replace("->", " -> ")
    return text.strip()


def collect(path: str) -> set:
    signatures = set()
    container = ""
    depth = 0
    container_depths = []
    pending = ""
    with open(path, encoding="utf-8") as handle:
        lines = handle.read().splitlines()
    in_comment = False
    for raw in lines:
        line = raw.split("//")[0] if "/**" not in raw else raw
        stripped = line.strip()
        if in_comment:
            if "*/" in stripped:
                in_comment = False
            continue
        if stripped.startswith("/**") or stripped.startswith("/*"):
            if "*/" not in stripped:
                in_comment = True
            continue
        if stripped.startswith("@available") and not DECLARATION_START.match(stripped):
            continue
        match = CONTAINER.search(stripped)
        if match and stripped.endswith("{"):
            container = re.split(r"::|\.", match.group(1))[-1]
            container_depths.append((depth, container))
        case_match = CASE_LINE.match(stripped)
        if case_match and container:
            signatures.add(f"{container}.case {case_match.group(1)}")
        elif DECLARATION_START.match(line) and not match:
            body = stripped.rstrip("{").strip()
            signatures.add(f"{container}.{normalize(body)}")
        depth += stripped.count("{") - stripped.count("}")
        while container_depths and depth <= container_depths[-1][0]:
            container_depths.pop()
            container = container_depths[-1][1] if container_depths else ""
    return signatures


# Contract signatures that a later release changes on purpose, mapped to the reason.
# Each one must also be listed in CHANGELOG.md.
KNOWN_DIFFERENCES = {}


def main() -> int:
    contract_path, current_path = sys.argv[1], sys.argv[2]
    contract = collect(contract_path)
    current = collect(current_path)
    known = sorted(contract - current & KNOWN_DIFFERENCES.keys())
    print(f"known differences: {len(known)}")
    for line in known:
        print(f"  ~ {line} -> {KNOWN_DIFFERENCES[line]}")
    missing = sorted(contract - current - KNOWN_DIFFERENCES.keys())
    added = sorted(current - contract)
    print(f"contract signatures: {len(contract)}, current signatures: {len(current)}")
    print(f"missing in current API: {len(missing)}")
    for line in missing:
        print(f"  - {line}")
    print(f"only in current API: {len(added)}")
    for line in added:
        print(f"  + {line}")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
