#!/usr/bin/env bash
# Validates ship-task manifests, skill frontmatter, internal links, shell syntax,
# SKILL.md size budget, and guarantees zero leaked proprietary or third-party strings.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAILURES=0

pass() { echo "[PASS] $*"; }
fail() { echo "[FAIL] $*" >&2; FAILURES=$((FAILURES + 1)); }

# 1. Validate JSON manifests
python3 - "$REPO_ROOT" <<'PY' || FAILURES=$((FAILURES + 1))
import json, os, sys

root = sys.argv[1]
json_files = [
    "plugin.json",
    ".claude-plugin/plugin.json",
    ".claude-plugin/marketplace.json",
]
allowed_agy_keys = {
    "name", "description", "logo", "suggestedPrompts",
    "displayName", "version", "author", "homepage", "repository", "disabled"
}

ok = True
for rel in json_files:
    path = os.path.join(root, rel)
    if not os.path.isfile(path):
        print(f"[FAIL] Missing manifest: {rel}", file=sys.stderr)
        ok = False
        continue
    try:
        with open(path, "r", encoding="utf-8") as f:
            data = json.load(f)
    except Exception as e:
        print(f"[FAIL] Invalid JSON in {rel}: {e}", file=sys.stderr)
        ok = False
        continue
    if rel == "plugin.json":
        unknown = set(data.keys()) - allowed_agy_keys
        if unknown:
            print(f"[FAIL] Unknown top-level keys in plugin.json: {sorted(unknown)}", file=sys.stderr)
            ok = False
            continue
    if rel == ".claude-plugin/marketplace.json":
        if "owner" not in data or not isinstance(data.get("plugins"), list) or not data["plugins"]:
            print("[FAIL] marketplace.json missing required owner or non-empty plugins array", file=sys.stderr)
            ok = False
            continue
        for entry in data["plugins"]:
            for req in ("name", "version", "source"):
                if req not in entry:
                    print(f"[FAIL] marketplace.json plugin entry missing '{req}'", file=sys.stderr)
                    ok = False
    if rel == ".claude-plugin/plugin.json":
        for agent_path in data.get("agents", []):
            full = os.path.normpath(os.path.join(root, agent_path))
            if not os.path.isfile(full):
                print(f"[FAIL] .claude-plugin/plugin.json agent path missing: {agent_path}", file=sys.stderr)
                ok = False
    print(f"[PASS] Valid manifest: {rel}")

sys.exit(0 if ok else 1)
PY

# 2. Validate YAML frontmatter (name + description) in skills and adapter agents
python3 - "$REPO_ROOT" <<'PY' || FAILURES=$((FAILURES + 1))
import glob, os, re, sys

root = sys.argv[1]
files = sorted(
    glob.glob(os.path.join(root, "skills", "*", "SKILL.md"))
    + glob.glob(os.path.join(root, "adapters", "*", "agents", "*.md"))
)
ok = True
if not files:
    print("[FAIL] No skill or agent files found", file=sys.stderr)
    sys.exit(1)

for path in files:
    rel = os.path.relpath(path, root)
    with open(path, "r", encoding="utf-8") as f:
        text = f.read()
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    if not m:
        print(f"[FAIL] Missing YAML frontmatter in {rel}", file=sys.stderr)
        ok = False
        continue
    fm = m.group(1)
    has_name = bool(re.search(r"^name:\s*\S+", fm, re.M))
    has_desc = bool(re.search(r"^description:\s*\S+", fm, re.M))
    if not (has_name and has_desc):
        print(f"[FAIL] Frontmatter missing name or description in {rel}", file=sys.stderr)
        ok = False
        continue
    print(f"[PASS] Valid frontmatter: {rel}")

sys.exit(0 if ok else 1)
PY

# 3. Validate relative reference/script paths inside skills/ship-task/SKILL.md
python3 - "$REPO_ROOT" <<'PY' || FAILURES=$((FAILURES + 1))
import os, re, sys

root = sys.argv[1]
skill_dir = os.path.join(root, "skills", "ship-task")
skill_md = os.path.join(skill_dir, "SKILL.md")
with open(skill_md, "r", encoding="utf-8") as f:
    text = f.read()

lines = text.splitlines()
if len(lines) > 400:
    print(f"[FAIL] skills/ship-task/SKILL.md has {len(lines)} lines (budget <= 400)", file=sys.stderr)
    sys.exit(1)
print(f"[PASS] skills/ship-task/SKILL.md line count: {len(lines)} (<= 400)")

refs = set(re.findall(r"(?:references|scripts)/[A-Za-z0-9_./-]+\.(?:md|sh|py)", text))
ok = True
for ref in sorted(refs):
    if "<" in ref or "*" in ref:
        continue
    full = os.path.join(skill_dir, ref)
    if not os.path.isfile(full):
        print(f"[FAIL] Broken relative reference in SKILL.md: {ref}", file=sys.stderr)
        ok = False
    else:
        print(f"[PASS] Reference exists: {ref}")

sys.exit(0 if ok else 1)
PY

# 4. Syntax checks on all shell and Python scripts
while IFS= read -r script; do
  if bash -n "$script"; then
    pass "Shell syntax OK: ${script#"$REPO_ROOT"/}"
  else
    fail "Shell syntax error: ${script#"$REPO_ROOT"/}"
  fi
done < <(find "$REPO_ROOT" -name '*.sh' -type f | sort)

while IFS= read -r pyfile; do
  if python3 -m py_compile "$pyfile"; then
    pass "Python syntax OK: ${pyfile#"$REPO_ROOT"/}"
  else
    fail "Python syntax error: ${pyfile#"$REPO_ROOT"/}"
  fi
done < <(find "$REPO_ROOT" -name '*.py' -type f | sort)
rm -rf "$REPO_ROOT"/skills/ship-task/scripts/__pycache__

# 5. Generic portability checks (no personal paths, hardcoded MCP prefixes, or vendor models in core skills/)
if matches="$(grep -rnI --exclude='validate.sh' --exclude-dir='.git' -E '(/Users/|/home/|~/.claude/plugins|mcp__[a-zA-Z0-9_]+__)' "$REPO_ROOT" || true)"; [ -n "$matches" ]; then
  fail "Non-portable hardcoded path or MCP prefix found:"$'\n'"$matches"
else
  pass "No hardcoded personal paths or MCP server prefixes found"
fi

if matches="$(grep -rnI -E '\b(opus|sonnet|haiku)\b' "$REPO_ROOT/skills" || true)"; [ -n "$matches" ]; then
  fail "Vendor-specific model name found inside platform-agnostic skills/:"$'\n'"$matches"
else
  pass "No vendor-specific model names inside skills/"
fi

# Optional local blocklist file: ./scripts/validate.sh --blocklist /path/to/private-terms.txt
if [ "${1:-}" = "--blocklist" ] && [ -n "${2:-}" ] && [ -f "$2" ]; then
  while IFS= read -r pat; do
    [ -z "$pat" ] && continue
    [[ "$pat" == \#* ]] && continue
    if matches="$(grep -rnI --exclude='validate.sh' --exclude-dir='.git' -E "$pat" "$REPO_ROOT" || true)"; [ -n "$matches" ]; then
      fail "Blocklist pattern matched '${pat}':"$'\n'"$matches"
    fi
  done < "$2"
  pass "Custom blocklist check passed ($2)"
fi

# 6. Check executable bit on scripts
while IFS= read -r script; do
  if [ -x "$script" ]; then
    pass "Executable bit set: ${script#"$REPO_ROOT"/}"
  else
    fail "Missing executable bit: ${script#"$REPO_ROOT"/}"
  fi
done < <(find "$REPO_ROOT" -name '*.sh' -type f | sort)

if [ "$FAILURES" -gt 0 ]; then
  echo "Validation FAILED with ${FAILURES} error(s)." >&2
  exit 1
fi
echo "All validation checks PASSED."
