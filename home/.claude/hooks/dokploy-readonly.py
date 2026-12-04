#!/usr/bin/env python3 -I
"""PreToolUse guard: allow only read-only (GET) Dokploy MCP tools.

The allowlist is generated from @dokploy/mcp's tools/list (readOnlyHint=true)
and lives next to this file in dokploy-readonly-tools.txt.
"""
import json, os, re, sys

name = json.load(sys.stdin).get("tool_name", "")
m = re.match(r"^mcp__dokploy-[a-z]+__(.+)$", name)
if not m:
    sys.exit(0)
allow_file = os.path.join(os.path.dirname(os.path.abspath(__file__)), "dokploy-readonly-tools.txt")
with open(allow_file) as f:
    allowed = {line.strip() for line in f if line.strip()}
if m.group(1) in allowed:
    sys.exit(0)
print(f"Blocked {name}: Dokploy MCP is read-only in this workspace (exploration only, never deploy). "
      "Ask the user to do this in the Dokploy UI.", file=sys.stderr)
sys.exit(2)
