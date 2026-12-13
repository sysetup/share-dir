# Pull Request

## Summary

- Explain what changed and why.

## Linked Issue

- Closes # (if applicable)

## Verification Checklist

- [ ] `bash tests/test_share_dir.sh` passes without privileges.
- [ ] Syntax and ShellCheck checks pass for the command and tests.
- [ ] `groff -ww -T utf8 -man man/share_dir.1 >/dev/null` produces no warnings.
- [ ] Help, manual, README and changelog match the command.
- [ ] The diff contains no secrets, private accounts or sensitive paths.

## Risk and Rollout Notes

- Note any breaking changes, migration steps, or edge cases reviewers should inspect closely.
