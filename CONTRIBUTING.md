# Contributing to share-dir

Keep the command focused on sharing existing directories with local users.

## Code of Conduct

Participation in this repository is governed by [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md). Please keep feedback constructive, technical, and respectful.

## Development Environment

Use Linux with Bash 5, the [runtime tools](README.md#usage), ShellCheck, shfmt and groff. Run tests as an ordinary account from a checkout below an allowed root. Tests create private disposable fixtures and require a filesystem and UID namespace that accept ACLs for another numeric UID.

## Coding and Architecture Conventions

- Use two spaces, LF, braced expansions and `set -euo pipefail`. Use the `shfmt -ln bash -i 2 -ci -bn` layout with one interior space at each end of arithmetic expressions.
- Pass paths as quoted arguments. Preserve the separation between validation and mutation. Keep the CLI, help, manual and tests aligned.
- Fix the underlying issue for every diagnostic. Suppression directives are prohibited.

## Running Verification Locally

Run from the repository root. Check each source separately with Bash.

```bash
bash -n bin/share_dir
bash -n tests/test_share_dir.sh
shellcheck bin/share_dir tests/test_share_dir.sh
groff -ww -T utf8 -man man/share_dir.1 >/dev/null
bash tests/test_share_dir.sh
```

The [CI workflow](.github/workflows/ci.yml) enables additional ShellCheck rules. Before a release, verify actual parent traversal, creation, reading, editing and revocation with distinct local accounts on an isolated Debian host.

## Commit and Pull Request Guidelines

- Keep each commit focused on one logical change.
- Use concise, imperative English commit messages matching `<type>: <summary>`, where `<type>` is one of `feat`, `fix`, `refactor`, `docs`, `test`, or `chore` (for example, `fix: preserve masked group rights`).
- Never commit secrets, personal data, hostnames, private IP addresses, or private ACL listings.
- Complete the checklist in [`.github/PULL_REQUEST_TEMPLATE.md`](.github/PULL_REQUEST_TEMPLATE.md) when opening a PR.

## Reporting Security Issues

Do **not** open a public issue or pull request for suspected security vulnerabilities. Follow [SECURITY.md](SECURITY.md) instead.
