# Security Policy

## Supported Versions

Security work targets the current `share_dir` source (`1.0.0-rc.1` pre-release).

## Built-In Security Model

- Use a trusted copy as administrator. Limit access to data trees under the supported roots. Keep the trees idle throughout validation and application. A lock serializes invocations of one executable. It cannot prevent arbitrary concurrent filesystem changes.
- The command checks the local recipient, parent traversal and the selected trees before granting access. It skips child symlinks, checks open descriptors and rejects nested mounts, special files, multiply linked files, set-ID files and ACL mask changes that would broaden unrelated rights.
- Named ACLs identify users by UID. Revoke grants before deleting or reusing accounts. Existing user-specific entries for the recipient are replaced or removed regardless of their origin. Preserve a private ACL backup for exact restoration.
- Owners can change permissions. Write access permits deletion and replacement subject to filesystem restrictions. Keep credentials, executable startup files and privileged inputs outside shared trees.
- Access probes use current login groups. Existing processes may retain different groups, open descriptors or working directories. A successful revocation concerns new access through the selected path. Copies, alternate paths and already open handles are outside its scope.
- Filesystem changes apply one entry at a time. Inspect the ACLs after any failure. Correct the cause and repeat the operation before relying on the result.

## Reporting a Vulnerability

**Please do not report security vulnerabilities through public GitHub issues, discussions, or pull requests.**

1. Use **GitHub Private Vulnerability Reporting** on this repository (`Security` tab -> `Advisories` -> `Report a vulnerability`).
1. If Private Vulnerability Reporting is not enabled on a mirror or fork, contact the repository maintainer privately via the channel listed at [SYSETUP.COM](https://sysetup.com) before any public disclosure.

### What to Include

To help reproduce and resolve the issue quickly, include:

- Git revision, operating system and ACL tool version.
- Affected command and options.
- Minimal reproduction steps and observed versus expected behavior.
- Any potential impact (privilege escalation, symlink traversal, ACL bypass, or unintended data exposure).

**Redaction reminder:** Strip real internal hostnames, private IP addresses, real employee usernames, and production data paths from all logs and examples.

## Response Expectations

This project is maintained on a best-effort basis with no formal SLA guarantee. Reports submitted through the private channel are reviewed as promptly as maintainer availability permits, and acknowledgement does not imply immediate remediation or public release timing.
