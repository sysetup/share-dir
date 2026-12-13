# share-dir

```text
   ____             __
  / __/_ _____ ___ / /___ _____ _/|
 _\ \/ // (_-</ -_) __/ // / _ > _<
/___/\_, /___/\__/\__/\_,_/ .__//
    /___/                /_/
> Systems development company.
```

[SYSETUP.COM](https://sysetup.com) · [Usage](#usage) · [Verification](#verification) · [Manual](man/share_dir.1) · [Security](SECURITY.md)

**1.0.0-rc.1** pre-release for Debian administrators. Share one or more existing directories with a local user. The [Bash command](bin/share_dir) changes POSIX ACLs in place. It creates no accounts, groups, services or configuration files.

## Usage

Use Debian 13 with Bash 5, `acl`, `util-linux`, GNU coreutils, findutils, grep, `getent` and Linux procfs. Run `./bin/share_dir --help` from the checkout without privileges.

Use a trusted copy as administrator for the following example. Replace `bob` and the paths with real local values. First inspect the ACLs and preview the read-only grant.

```bash
./bin/share_dir show /srv/photos /srv/music
./bin/share_dir grant --dry-run bob /srv/photos /srv/music
```

Keep the trees idle and back up existing ACLs before applying changes. Each command below is a separate operation.

| Task | Command |
| --- | --- |
| Share both folders for reading | `./bin/share_dir grant bob /srv/photos /srv/music` |
| Allow editing, creation, renaming and deletion in one | `./bin/share_dir grant --rw bob /srv/music` |
| Return to read-only access | `./bin/share_dir grant bob /srv/music` |
| Remove the user's named entries | `./bin/share_dir revoke bob /srv/photos /srv/music` |

Choose distinct, non-overlapping directories below `/home/USER`, `/srv`, `/mnt` or `/media`. Use absolute paths without symlinks. The recipient must be a local login with UID 1000 through 65533. If traversal fails, the command identifies the first blocked ancestor and stops before granting access. It preserves ownership and parent permissions.

- **Inheritance** applies to ordinary new files and directories. A restrictive creation mode such as `0600` can limit access. Moving files into a directory can retain their previous ACLs.
- **Ownership** takes precedence over named ACLs. A writer owns files they create. A read-only grant stops if the recipient owns any item. Sharing in one direction does not guarantee access in the reverse direction.
- **Revocation** also removes matching manual ACL entries. Group or other permissions can still allow access. Exit `1` indicates residual access or operational failure. Exit `2` indicates invalid input. Inspect with `show` before retrying a partial update.

## Verification

Run `bash tests/test_share_dir.sh` as an ordinary user in a checkout under an allowed root. The [tests](tests/test_share_dir.sh) use real ACLs on disposable files and simulate identity switching. They require a filesystem and UID namespace that accept another numeric UID. Verify access with distinct accounts on an isolated host before deployment. See [contributing](CONTRIBUTING.md) for static checks and [CI](.github/workflows/ci.yml) for automation.

## Support and license

Use the issue tracker for redacted bug reports and [private reporting](SECURITY.md) for vulnerabilities. See the [manual](man/share_dir.1) for filesystem limits and the [changelog](CHANGELOG.md) for release history. [MIT license](LICENSE).
