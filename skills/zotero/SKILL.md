---
name: zotero
description: Search and edit the Zotero library, read papers and manage notes and PDF annotations through the Pi5 shell.
---

# Zotero

Use Pi5 run for `zotero-cli` in web mode. Browse `zotero-cli --help` and the relevant subcommand's help. Use `--json`, check `ok`, and page through results as needed. Start with `zotero-cli --json search "$query" --detail keys_only` and inspect metadata before making changes.

Use `get children` to distinguish a parent item from a PDF attachment. Read only the pages needed with `read`. The client retrieves synced attachments over WebDAV. Report a missing file separately from a missing library item. Desktop-only actions and semantic indexing are outside this workflow.

For annotations use the PDF attachment key. Preview highlights with `annotations batch --dry-run` and check the matched words and pages before writing. Inspect individual outcomes and verify saved annotations with `annotations list`. Retry only failed items.
