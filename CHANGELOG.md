# Changelog

This history covers the local directory sharing CLI and its supporting files for administrators and contributors. The CLI follows Semantic Versioning.

## 1.0.0-rc.1 - 2026-12-12

### Added

- Added the [share_dir CLI](bin/share_dir) to grant one local user read-only or read-write access to existing directories through POSIX ACLs using `grant`, `show`, and `revoke`.
- Preserved file ownership and unrelated effective permissions during ACL updates, failed read-only grants on recipient-owned entries, and reported residual access after revocation.
- Added the [section-1 manual](man/share_dir.1), [non-privileged test suite](tests/test_share_dir.sh), [security policy](SECURITY.md), [contribution guide](CONTRIBUTING.md), and [CI workflow](.github/workflows/ci.yml).

## Sources and coverage limits

Pre-release behavior is defined by the [command](bin/share_dir) and [manual](man/share_dir.1). This changelog records source changes only and makes no deployment claims.
