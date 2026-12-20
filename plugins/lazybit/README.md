# LazyBit for Claude

Set up and run [LazyBit](https://lazybit.ai) on your website from Claude. LazyBit adds two products to a
website, one script tag each: an **AI agent** that answers visitors from the site's own pages and documents,
and **Translate**, which shows the whole site in its visitors' languages. With this plugin, Claude adds your
site, puts the tags into your code, verifies the domain and switches both products on — and later tunes them
and reports how visitors use them.

## Install

In Claude Code:

```
/plugin marketplace add lazybit-ai/lazybit-plugin
/plugin install lazybit@lazybit
```

## Sign in

The plugin connects two MCP servers:

- `lazybit` (`https://dashboard.lazybit.ai/mcp`) — your LazyBit account. It asks you to sign in once: a
  LazyBit page opens in your browser, you sign in and click **Allow**. Owners and admins of a LazyBit account
  can connect. In Claude Code: `/mcp`, then `plugin:lazybit:lazybit` → Authenticate.
- `lazybit-docs` (`https://lazybit.ai/docs/mcp`) — LazyBit's public guides and plans. No sign-in.

The plugin asks for no keys or tokens and reads nothing from your machine besides the project you work in.

## Skills

| Skill | Ask for example |
|---|---|
| `lazybit-setup` | "Set up LazyBit on this site." |
| `lazybit-configure` | "Make the chat answers shorter and call the assistant Mia." |
| `lazybit-knowledge-base` | "What do visitors ask that the agent cannot answer? Fix it." |
| `lazybit-report` | "How did the LazyBit agent do this month?" |
| `lazybit-translate` | "Add German and Polish, and never translate our product names." |

## Data

What Claude sends goes to your LazyBit account through the `lazybit` server: the settings and documents you
ask it to change, and the site details it needs for the setup. Reports show topics and counts; visitors'
conversations stay in the LazyBit dashboard. Claude asks you before it deploys, and shows you every change to
your code. Every change it makes is listed in the dashboard under **Activity**.

## What it cannot do

Deleting a site or the account, your own AI provider key, billing and plans, and the team stay in the LazyBit
dashboard.

Docs: [Connect your AI](https://lazybit.ai/connect-ai) · Privacy: [lazybit.ai/privacy](https://lazybit.ai/privacy) ·
Support: support@lazybit.ai

The plugin (manifests and skills) is MIT-licensed. The LazyBit service it connects to is not open source.
