#!/bin/sh
# Builds the ZIP for OpenAI's plugin directory (Codex / ChatGPT), uploaded at https://platform.openai.com/plugins.
#
# The directory package differs from the root .codex-plugin/ (which `codex plugin marketplace add` reads):
# one MCP server only (`lazybit`), review test cases and publication data in the manifest. Its manifest and
# MCP config live in openai/; the skills are copied from the root skills/ (edit them there only), with the
# lines that point at the second server (`lazybit-docs`, not in this package) rewritten.
#
#   sh scripts/build-codex-zip.sh            draft: a missing demo recording is a warning
#   sh scripts/build-codex-zip.sh --release  the demo recording URL is required
#
#   DEMO_RECORDING_URL=https://... sh scripts/build-codex-zip.sh --release
#
# Output: dist/lazybit-codex-<version>.zip
set -eu
cd "$(dirname "$0")/.."

MODE=draft
[ "${1:-}" = "--release" ] && MODE=release

VERSION=$(python3 -c 'import json; print(json.load(open("openai/plugin.json"))["version"])')
STAGE=dist/lazybit-codex-$VERSION
ZIP=dist/lazybit-codex-$VERSION.zip

mkdir -p dist
[ -e "$STAGE" ] && find "$STAGE" -depth -delete
[ -e "$ZIP" ] && find "$ZIP" -delete
mkdir -p "$STAGE/.codex-plugin" "$STAGE/assets"

cp assets/icon.png assets/logo-512.png "$STAGE/assets/"
cp openai/.mcp.json "$STAGE/.mcp.json"
cp LICENSE "$STAGE/LICENSE"
rsync -a --exclude '.DS_Store' skills/ "$STAGE/skills/"

STAGE="$STAGE" MODE="$MODE" DEMO_RECORDING_URL="${DEMO_RECORDING_URL:-}" python3 - <<'PY'
import json, os, re, struct, sys

stage, mode = os.environ["STAGE"], os.environ["MODE"]
demo = os.environ["DEMO_RECORDING_URL"].strip()
errors, warnings = [], []

# --- skills: drop the references to the lazybit-docs server (one server per directory plugin) ---
setup = os.path.join(stage, "skills/lazybit-setup/SKILL.md")
text = open(setup, encoding="utf-8").read()
rewrites = [
    ("For questions about how LazyBit works, search the `lazybit-docs` server (`search_lazybit_docs`).",
     "For how LazyBit works, read `get_sdk_docs` on the same server."),
    ("0. If the user has no LazyBit account yet, call `get_started` on the `lazybit-docs` server (pass `client` = which\n"
     "   assistant you are) and give the user its sign-up link.",
     "0. If the user has no LazyBit account yet, give them the sign-up link https://lazybit.ai/connect-ai."),
]
for old, new in rewrites:
    if old not in text:
        errors.append(f"skills/lazybit-setup/SKILL.md changed: rewrite anchor not found: {old[:60]!r}… (update scripts/build-codex-zip.sh)")
    text = text.replace(old, new)
open(setup, "w", encoding="utf-8").write(text)

for root, _, files in os.walk(os.path.join(stage, "skills")):
    for f in files:
        p = os.path.join(root, f)
        rel = os.path.relpath(p, stage)
        body = open(p, encoding="utf-8").read()
        for word in ("lazybit-docs", "search_lazybit_docs", "get_started", "Claude", "/mgmt"):
            if word in body:
                errors.append(f"{rel}: mentions {word!r}")
        if f == "SKILL.md":
            m = re.match(r"---\n(.*?)\n---\n", body, re.S)
            fm = dict(re.findall(r"^(\w+):\s*(.+)$", m.group(1), re.M)) if m else {}
            if not fm.get("name") or not fm.get("description"):
                errors.append(f"{rel}: front matter needs name and description")
            elif fm["name"] != os.path.basename(root):
                errors.append(f"{rel}: name {fm['name']!r} differs from its folder")

# --- MCP config ---
mcp = json.load(open(os.path.join(stage, ".mcp.json")))
servers = mcp.get("mcpServers", {})
if len(servers) != 1:
    errors.append(f".mcp.json: exactly one MCP server allowed, found {len(servers)}")
for name, s in servers.items():
    if not s.get("url", "").startswith("https://"):
        errors.append(f".mcp.json {name}: url must be https")
    if s.get("headers"):
        errors.append(f".mcp.json {name}: headers are not allowed")
    auth = s.get("extensions", {}).get("com.openai", {}).get("auth", {})
    if auth.get("type") != "oauth":
        errors.append(f".mcp.json {name}: auth.type must be oauth")
    for k in ("authorizationUrl", "tokenUrl", "registrationUrl"):
        if not str(auth.get(k, "")).startswith("https://"):
            errors.append(f".mcp.json {name}: auth.{k} must be an https URL")
    if auth.get("client") != {"mode": "dcr"}:
        errors.append(f".mcp.json {name}: auth.client must be {{\"mode\": \"dcr\"}}")

# --- manifest ---
man = json.load(open("openai/plugin.json"))
review = man["extensions"]["com.openai"]["review"]
if demo:
    review["demo_recording_url"] = demo
if not review.get("demo_recording_url"):
    review.pop("demo_recording_url", None)
    (errors if mode == "release" else warnings).append(
        "review.demo_recording_url is not set (required for MCP review): pass DEMO_RECORDING_URL=https://…")
elif not review["demo_recording_url"].startswith("https://"):
    errors.append("review.demo_recording_url must be an https URL")

def limit(path, value, n):
    if not isinstance(value, str) or not value.strip():
        errors.append(f"plugin.json {path}: required")
    elif len(value) > n:
        errors.append(f"plugin.json {path}: {len(value)} chars, max {n}")

if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", man.get("name", "")) or len(man["name"]) > 64:
    errors.append("plugin.json name: lowercase letters, numbers and single hyphens, max 64")
if not re.fullmatch(r"\d+\.\d+\.\d+", man.get("version", "")):
    errors.append("plugin.json version: semantic version x.y.z")
limit("description", man.get("description"), 4000)
limit("author.name", man.get("author", {}).get("name"), 120)
if len(man.get("keywords", [])) > 25:
    errors.append("plugin.json keywords: max 25")
ui = man.get("interface", {})
limit("interface.displayName", ui.get("displayName"), 30)
limit("interface.shortDescription", ui.get("shortDescription"), 30)
limit("interface.longDescription", ui.get("longDescription"), 4000)
limit("interface.developerName", ui.get("developerName"), 80)
limit("interface.category", ui.get("category"), 200)
caps = ui.get("capabilities")
if not isinstance(caps, list) or len(caps) > 20 or any(len(c) > 120 for c in caps):
    errors.append("plugin.json interface.capabilities: list, max 20 items of 120 chars")
for k in ("websiteURL", "supportURL", "privacyPolicyURL", "termsOfServiceURL", ):
    v = ui.get(k, "")
    if not v.startswith("https://") or len(v) > 1024:
        errors.append(f"plugin.json interface.{k}: https URL, max 1024")
prompts = ui.get("defaultPrompt", [])
if len(prompts) > 3 or len(set(prompts)) != len(prompts) or any(len(p) > 128 or "@" in p for p in prompts):
    errors.append("plugin.json interface.defaultPrompt: max 3 unique prompts of 128 chars, no @mentions")

def png_size(path):
    with open(path, "rb") as f:
        head = f.read(24)
    if head[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    return struct.unpack(">II", head[16:24])

for k in ("composerIcon", "logo"):
    rel = ui.get(k, "")
    p = os.path.join(stage, rel)
    if not rel.startswith("./") or not os.path.isfile(p):
        errors.append(f"plugin.json interface.{k}: {rel!r} is not a file in the package")
        continue
    size = png_size(p)
    if not size or size[0] != size[1] or size[0] < 48 or size[0] > 4096 or os.path.getsize(p) > 5 * 1024 * 1024:
        errors.append(f"plugin.json interface.{k}: square PNG 48–4096 px, max 5 MiB (got {size})")

ext = man["extensions"]["com.openai"]
if not os.path.isfile(os.path.join(stage, ext.get("onboardingSkill", "-"))):
    errors.append("plugin.json onboardingSkill: file not in the package")
tc = review.get("test_cases", {})
pos, neg = tc.get("positive", []), tc.get("negative", [])
if len(pos) != 5:
    errors.append(f"review.test_cases.positive: exactly 5, found {len(pos)}")
if len(neg) != 3:
    errors.append(f"review.test_cases.negative: exactly 3, found {len(neg)}")
for i, c in enumerate(pos):
    for k in ("description", "prompt", "expected_behavior"):
        if not str(c.get(k, "")).strip():
            errors.append(f"review.test_cases.positive[{i}].{k}: required")
    if not c.get("tools_triggered"):
        errors.append(f"review.test_cases.positive[{i}].tools_triggered: required")
for i, c in enumerate(neg):
    for k in ("description", "prompt"):
        if not str(c.get(k, "")).strip():
            errors.append(f"review.test_cases.negative[{i}].{k}: required")
if not isinstance(review.get("commerce"), bool):
    errors.append("review.commerce: boolean")
if not str(ext.get("publication", {}).get("release_notes", "")).strip():
    errors.append("publication.release_notes: required")

forbidden = ("test_credentials", "reviewer_instructions", "hooks", "apps")
def walk(o, path=""):
    if isinstance(o, dict):
        for k, v in o.items():
            if k in forbidden:
                errors.append(f"plugin.json: {path}{k} must not be in the package")
            walk(v, f"{path}{k}.")
    elif isinstance(o, list):
        for v in o:
            walk(v, path)
walk(man)

with open(os.path.join(stage, ".codex-plugin/plugin.json"), "w", encoding="utf-8") as f:
    json.dump(man, f, indent=2, ensure_ascii=False)
    f.write("\n")

for w in warnings:
    print(f"warning: {w}", file=sys.stderr)
if errors:
    for e in errors:
        print(f"error: {e}", file=sys.stderr)
    sys.exit(1)
PY

# Nothing that must stay out of a public directory package.
for f in .claude-plugin .app.json hooks hooks.json AGENTS.md mcp_config.json gemini-extension.json; do
  if [ -e "$STAGE/$f" ]; then echo "error: $f must not be in the package" >&2; exit 1; fi
done

(cd "$STAGE" && zip -qrX "../$(basename "$ZIP")" . -x '*.DS_Store')
echo "built $ZIP ($MODE)"
(cd "$STAGE" && find . -type f | sort)
