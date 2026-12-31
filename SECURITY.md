# Security policy

This repository intentionally contains no passwords, access tokens, private SSH keys, or 1Password exports. Revoke any secret committed by mistake and remove it from history immediately.

## Supply-chain posture

- GitHub Actions have read-only default permissions and pin actions to immutable commit hashes.
- Dependabot proposes updates to GitHub Actions; review each update before merging.
- `packages/bundle` declares desired packages but Homebrew packages are third-party supply-chain inputs. Review changes before merging and inspect cask/formula provenance for sensitive tooling.
- `setup.sh` and `dot init` do not download or execute a remote installer. Homebrew must be installed through its official, user-reviewed installation flow before the bootstrap runs.

