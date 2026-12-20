# OpenAI plugin directory package

The package uploaded to OpenAI's plugin directory (Codex and ChatGPT) at <https://platform.openai.com/plugins>.
It differs from the root `.codex-plugin/` that `codex plugin marketplace add` reads: one MCP server only
(`lazybit`), and the review test cases and publication data in the manifest.

- `plugin.json` becomes `.codex-plugin/plugin.json` in the ZIP; `.mcp.json` goes to the ZIP root.
- Skills are copied from the root `skills/` (edit them there only).
- Build: `sh scripts/build-codex-zip.sh` (draft) or
  `DEMO_RECORDING_URL=https://… sh scripts/build-codex-zip.sh --release` → `dist/lazybit-codex-<version>.zip`.
  The script validates the JSON, the field limits, the test cases and the icons.
- Reviewer credentials never go here: they are entered in the portal's Review details.
