---
name: lazybit-report
description: Write a short report on how LazyBit is used on the user's sites — conversations, topics visitors ask about, knowledge base, translation and credits for a period. Use when the user asks how the agent is doing, for usage, credits or a weekly or monthly summary.
---

# Report on LazyBit usage

1. `get_account` for the plan and sites, `get_stats` with `kind` `usage` for credits used and left.
2. Per site and period, `get_stats` with `kind` `agent` (conversations, resolved share), `insights` (top topics),
   `knowledge_base` (what the knowledge base answered and missed) and, on Business, `knowledge_gaps` (the topics the
   agent could not fully answer).
3. `get_recent_changes` for what was changed in the period, by people or assistants.
4. Write it short: the numbers that moved, the three topics asked most, the gaps (topics left unresolved), what
   to do next — for gaps, offer the `lazybit-knowledge-base` skill. If the plan's credits run low, say when, and
   that the owner changes the plan in the dashboard.
