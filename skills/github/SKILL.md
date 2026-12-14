---
name: github
description: Use GitHub through the Pi5 shell for repositories, issues, pull requests, reviews, releases and Actions.
---

# GitHub

Use Pi5 run for `gh`. Pass `--repo OWNER/REPO` explicitly because the shell can be outside the working checkout. Discover commands with `gh <group> --help` and request only the fields needed with `--json` and `--jq`.

Use `gh api` for missing operations. Specify `--method GET` when adding query fields to a read, since fields otherwise imply POST. Follow pagination. Verify the target repository, branch and issue or pull request number before changes. Check for an existing result before retrying a write. Keep ordinary working-tree operations in the intended checkout.
