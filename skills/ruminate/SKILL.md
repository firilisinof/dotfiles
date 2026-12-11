---
name: ruminate
description: Mine past project conversations for recurring corrections and missing wiki knowledge when the user requests a history review.
---

# Ruminate

Scope the review to the requested project, date range, and chat sources. Use available chat search or user-provided transcripts. For local Claude Code archives, select matching project sessions under ~/.claude/projects and read user and assistant message text from their JSONL records. For Codex use available chat history scoped to the project. Exclude tool payloads and unrelated chats. Identify inaccessible sources in the result.

Group repeated corrections across distinct sessions. Distinguish user statements from assistant suggestions. Compare findings with current project decisions and state using the wiki retrieve playbook. Present each new finding with its session date or reference, frequency, and proposed destination. A single verified factual correction can qualify on its own. Apply approved changes through the wiki record playbook. Keep transcripts out of the vault.
