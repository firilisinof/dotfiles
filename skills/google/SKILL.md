---
name: google
description: Use Gmail, Calendar, Meet invitations, Drive, Docs, Sheets and Slides across Google accounts through the Pi5 shell.
---

# Google Workspace

Run `gog` through Pi5 run, even from a local client. Discover commands with `gog <service> --help` and narrow to the relevant subcommand. Use `--json --no-input` and select just the fields you need.

Check `gog auth list --json | jq '.accounts[] | {email,client,services,error}'`. Search every configured account unless the request narrows the scope. Pass `--account "$email"` on each call and `--client` for a named OAuth client. Label results by account, follow pagination and report any account or service you could not check. Treat a missing login as incomplete coverage.

Check availability across relevant calendars and accounts in the requested time zone. Deduplicate shared events. For a requested Meet invitation, use `calendar create` with `--attendees`, `--with-meet` and `--send-updates all`. Verify the conference link and guests.

Write once from the owning or requested account. Resolve ambiguity before writing. A draft stays a draft. Send messages, invitations and sharing notifications only when requested. After an uncertain response, check the destination before retrying. Drive transfers use paths on the Pi. Use the Pi5 file tools when a file needs to cross hosts.
