# Changelog

All notable changes to this project are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
This project uses [semantic versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

## [1.3.1] - 2026-12-15

### Changed

- `lib/citrus-build`: vendored library 1.6.4 (from 1.6.0). Off `main`,
  Stage 4d of `./build` no longer fails on an open Dependabot pull
  request whose added lines are already in the working tree, so a fix
  can be proved on `dev` before it is released; `main` and a detached
  HEAD stay strict. The refresh also takes the toolchain and Stage 4
  changes of 1.6.1 and 1.6.2, and a `docker-cli` pin that Alpine 3.25
  still carries (1.6.3 pinned a version it had dropped).

## [1.3.0] - 2026-12-08

### Changed

- `requirements.txt`: jcs 0.3.0 (from 0.2.1). Its hashes were checked
  against PyPI.
- An integer that no IEEE 754 double represents without loss, such as
  `9007199254740993`, is now an error instead of being silently rounded
  to a different value. So is an integer beyond the double range, which
  0.2.1 failed on with a Python traceback. Store such values as strings.
- An integer literal that names a double without loss is read as that
  double: either it equals the double exactly, or it is the double's
  canonical form. So canonical output, such as `1152921504606847000`,
  canonicalizes to itself. jcs 0.3.0 alone rejects it.
- `README.md`: new "Numbers and errors" section.
- `.github/dependabot.yml`: the Python base image takes patch updates
  only. Minor and major updates are ignored by update type, which also
  excludes pre-releases of the next minor version. The old version
  wildcards (`3.15.0a*` and others) never matched the `-alpine` tags.

## [1.2.0] - 2026-12-08

### Changed

- `build`: replaced the generated build script with the vendored citrus
  build library 1.6.0 (`lib/citrus-build/`, copied from
  shared-github-workflows) and its settings file, `build.conf`. The
  build now runs in a pinned toolchain container, so the host needs
  only Docker and Bash 3.2 or later. Docker Scout runs on the host after
  the container, and is skipped when its CLI plugin is not installed.
- `build` and CI: an open Dependabot pull request now fails the build
  and the CI scan gate. Apply the update, or close the pull request
  when it is superseded or declined.
- CI: the shared pipeline (`pipeline.yml@v1`, now shared-github-workflows
  1.6.0) gates on Grype and Docker Scout as well as Trivy.
- `Dockerfile`: `USER 10001` (the `UID` build argument's default)
  replaces the account name, for hadolint v2.15.0's DL3066. The image
  runs as the same user as before.
- `README.md`: the Building section describes the library and all
  three gating scanners.
- `.gitignore`: stop ignoring `lib/citrus-build/`.

### Fixed

- `build`: Grype now fails the build on a HIGH or CRITICAL finding.
  The old build labeled Grype "gating" but never passed `--fail-on`
  or checked its exit status, so a Grype finding never failed it.

### Removed

- `build --push`, `--platform`, `--no-sbom`, and `--no-provenance`.
  `./build` never publishes; the CI pipeline publishes version tags.
- Three tests in `test/05-fix-regressions.bats` that searched the old
  build script's text. The library's own test suite covers the
  behaviors they guarded.

## [1.1.9] - 2026-12-07

### Fixed

- `Dockerfile`: stop pinning `musl`/`musl-utils` 1.2.6-r6 from Alpine
  edge. The pin targeted an exact edge-repo version that edge has since
  moved past (it keeps no old package builds), which broke the build
  with an unresolvable `apk` package conflict. Alpine 3.24's stable repo
  now ships the CVE-2026-107891 fix natively at `musl 1.2.6-r3`
  (confirmed against `secdb.alpinelinux.org/v3.24/main.json`), so the
  existing `apk upgrade --no-cache` already installs the patched
  version and the edge workaround is no longer needed.

### Security

- `.scoutignore` (new): suppress two Docker Scout findings confirmed as
  false positives against Alpine's own vulnerability database —
  CVE-2026-107891 (musl 1.2.6-r3) and CVE-2026-140044 (busybox
  1.37.0-r32). Scout's advisory feed names a "fixed version" that
  belongs to Alpine edge's own, independently incrementing revision
  numbering for the same upstream fix, not evidence that the installed
  3.24-stable package lacks it.

## [1.1.8] - 2026-11-15

### Security

- `gitleaks-ci.yml`: check out full history and scan every commit in the
  pushed or pull-request range, instead of only the tip of a shallow
  clone. A secret added and then removed within one push is now
  detected. Upgrades `actions/checkout` to v7.0.1 and gitleaks to
  v8.30.1, and adds a 15-minute job timeout.
- `Dockerfile`: moved the base image from `python:3.14.8-alpine3.24` to
  `python:3.15.2-alpine3.24` (both stages), resolving CVE-2026-115557
  (Critical), CVE-2026-119170 (High), and CVE-2026-87910,
  CVE-2026-114583, CVE-2025-15367, and CVE-2026-12345 (Medium). No
  released 3.14.x fixes CVE-2026-119170.
- `Dockerfile`: require `zlib>=1.4-r0`, resolving CVE-2026-4738
  (Critical). The lower bound fails the build instead of shipping the
  vulnerable base-image `zlib` from a stale `apk upgrade` cache layer.
- `Dockerfile`: install patched `musl` and `musl-utils` 1.2.6-r6 from
  Alpine edge, resolving Docker Scout's CVE-2026-107891 (High) finding.
  Remove the edge pin after Alpine publishes these packages for 3.24.
- `Dockerfile`: remove the unused `sqlite-libs` package and Python
  `sqlite3` module from the final image, eliminating four High, six
  Medium, and one Low `sqlite-libs` CVE (CVE-2026-119371 through
  CVE-2026-119379, CVE-2026-119586, CVE-2026-119591) that have no fix
  in Alpine 3.24.
- `.grype.yaml`: removed the CVE-2025-15367 and CVE-2026-12345 ignore
  entries; added CVE-2026-116566 (Medium, fixed only in Python 3.16).

### Fixed

- `.gitleaks.toml`: remove the `[allowlist]` block that held only a
  fingerprint, which Gitleaks 8.30.1 rejects as an empty allowlist
  ("Failed to load config"), and explicitly extend the default rules.
- `.gitleaksignore`: record the historical README false positive by its
  exact fingerprint, the supported mechanism for fingerprint exceptions.
- `Dockerfile`: retry the Alpine edge `musl` install up to three times,
  15 seconds apart, and verify `musl-1.2.6-r6` is installed. A single
  transient TLS failure fetching the edge index failed the `main` build.

### Changed

- `CONTRIBUTING.md`: document the protected `main` branch, required
  checks, and owner-only `v*` tag policy.

## [1.1.7] - 2026-10-28

### Security

- `Dockerfile`: pinned `jq=1.8.2-r0`, replacing `jq=1.8.1-r0`, which the
  Alpine 3.22 index had already superseded (the stale pin broke
  `apk add` with a `world[jq=1.8.1-r0]` constraint conflict).
- `Dockerfile`: bumped base image from `python:3.14.5-alpine3.22` to
  `python:3.14.8-alpine3.24` (both stages), resolving CVE-2026-6100
  (Critical), CVE-2026-7210 (Critical), CVE-2026-3298 (High),
  CVE-2026-4786 (High), CVE-2026-11940 (High), CVE-2026-11972 (High),
  CVE-2026-15308 (High), CVE-2026-19445 (Critical), CVE-2026-19553
  (High), CVE-2026-9669 (High), and a further batch of Medium/Low
  Python CVEs, plus HIGH `sqlite-libs` CVE-2025-70873, CVE-2026-11822,
  and CVE-2026-11824, and Medium `busybox` CVE-2025-60876's prior
  Alpine 3.22 instance (a fix-less 3.24 recurrence of the same CVE ID
  remains, still suppressed).
- `.grype.yaml`: removed five now-stale ignore entries
  (CVE-2026-6100, CVE-2026-7210, CVE-2026-3298, CVE-2026-4786,
  CVE-2025-70873) resolved by the base-image bump above; added two new
  Medium-severity entries (CVE-2025-15367, CVE-2026-12345) for Python
  CVEs only fixed in 3.15 pre-releases.
- `SECURITY.md`: updated vulnerability status, dependency pinning
  table, and base-image references for the 3.14.8/Alpine 3.24 bump;
  documented the unfixed `busybox`/`busybox-binsh`/`ssl_client`
  (CVE-2025-60876) and Docker Scout `musl` (CVE-2026-107891,
  unspecified severity) findings, neither of which has a patched
  Alpine 3.24 package yet.
- `test/05-fix-regressions.bats`: updated the base-image pin assertion
  to `python:3.14.8-alpine3.24`.
- `build`: Docker Scout's `docker scout cves` invocation never set a
  non-zero exit code on findings, so Stage 4c never actually gated
  the build despite being documented and tested as gating. Added
  `--exit-code --only-severity critical,high`, matching the
  Critical/High gate already enforced by Trivy and Grype.

## [1.1.6] - 2026-06-10

### Security

- `Dockerfile`: bumped base image from `python:3.14.1-alpine3.22` to
  `python:3.14.5-alpine3.22`, resolving CVE-2025-13462 (Critical),
  CVE-2026-4224 (High), and CVE-2026-3644 (High).
- `.grype.yaml`: suppress CVE-2026-7210 (Critical) for the Python binary;
  no stable 3.14.x fix available — only addressed in the 3.15.0b2
  pre-release.  Remove when a 3.14.x patch ships.

### Changed

- `build`: added advisory stages 5f (metrics via scc) and 5g (security via
  graudit); pinned `SCC_IMAGE` to `v3.7.0`.

## [1.1.5] - 2026-05-03

### Security

- `requirements.txt`: added SHA-256 hash pins for `jcs==0.2.1` (both wheel
  and sdist).  `pip install --require-hashes` is now enforced in the
  Dockerfile, preventing supply-chain substitution attacks.
- `Dockerfile`: pinned the Alpine minor version (`alpine3.22`) so the OS
  package set is fully reproducible across builds.
- `test/bin/image-structure`: validated `__1121CITRUS_APP_DIR` against a
  safe-character allowlist before interpolating it into a shell command,
  closing a potential shell-injection vector.
- `ci.yml`: removed the unnecessary `id-token: write` permission from the
  `push` job (Docker Hub auth uses secrets, not OIDC).
- `.grype.yaml`: suppress CVE-2026-6100 (Critical), CVE-2026-3298 (High),
  and CVE-2026-4786 (High) for the Python 3.14.1 binary; no upstream fix
  available for any of the three as of 2026-05-04.
- `.grype.yaml`: fix package name `sqlite` → `sqlite-libs` so
  CVE-2025-70873 (High) is correctly matched and suppressed.
- `.grype.yaml`: add CVE-2025-60876 (Medium) for `busybox`/`busybox-binsh`/
  `ssl_client`; no fix in Alpine 3.22 yet.
- `SECURITY.md`: document all unfixable Python and Alpine CVEs; correct base
  image reference to `python:3.14.x-alpine3.22`; update scan date to
  2026-05-04.

### Fixed

- `README.md`: suppress false-positive `generic-api-key` secret detection in
  CI scans.
- `README.md`: `--read-only --tmpdir /tmp` was incorrect Docker syntax;
  corrected to `--read-only --tmpfs /tmp`.

### Changed

- `ci.yml`: updated `trivy-action` from `0.35.0` to `v0.36.0` (ships Trivy
  v0.70.0).
- `build`: regenerate scripts with Gitleaks advisement support and tool
  version bumps (Grype v0.87.0→v0.112.0, Hadolint v2.12.0→v2.14.0,
  Shellcheck v0.10.0→v0.11.0, Trivy 0.62.1→0.70.0).
- `build`: dive output filtered to suppress unchanged-layer noise.
- `build`: `--tag IMAGE:latest` is no longer applied when `VERSION=dev`
  (the default) to prevent development builds from silently shadowing a
  production `:latest` tag in the local Docker daemon.
- `ci.yml`: the build stage no longer tags the image `:latest`; that tag is
  reserved for the push stage and only applied on version tags (`vX.Y.Z`).
- `ci.yml`: Trivy `exit-code` changed from `0` to `1` (scan now blocks the
  pipeline on fixable vulnerabilities); `ignore-unfixed: true` added to
  suppress unactionable noise.
- `build`: Trivy run now passes `--exit-code 1` and `--ignore-unfixed` for
  consistency with CI; Docker socket mount is now read-only (`:ro`).
- `src/canonicalize_json.py`: `__version__` now reads from the `APP_VERSION`
  environment variable (injected at build time) rather than a hardcoded
  `'0.1'` literal.
- `src/canonicalize_json.py`: narrowed bare `except Exception` to
  `except (TypeError, ValueError)` with an explanatory comment.
- Copyright year ranges updated to `2025–2026` across all source files.
- `test/bin/canonicalize`, `test/bin/prettify`: added `set -euo pipefail`,
  copyright/SPDX headers, and a `_run` helper to reduce repetition.

### Added

- `.github/workflows/gitleaks-ci.yml`: Gitleaks secrets scan workflow.
- `.github/dependabot.yml`: automated weekly PRs for GitHub Actions, Docker,
  and pip dependency updates; pre-release Python versions (alpha, beta, RC)
  excluded from Docker ecosystem updates.
- `test/bin/canonicalize`: seven new test cases — empty object `{}`, empty
  array `[]`, top-level string scalar, top-level number scalar, deeply nested
  recursive sorting, Unicode code-point key ordering, and empty-input
  rejection.
- `test/bin/prettify`: three new test cases — `INDENT=0`, `INDENT=7`
  (boundary), and a default-compact (no-prettify) guard.
- `CONTRIBUTING.md`: contributor guidelines, dependency-bump instructions,
  and coding conventions.
- `CHANGELOG.md`: this file.
- `README.md`: corrected `--tmpdir` → `--tmpfs` in the hardening example;
  added Attributions and Provenance table; added SBOM/provenance inspection
  commands; documented the `--require-hashes` supply-chain hardening.

### Removed

- `.gitignore`: removed a duplicated block of Python ignore patterns that
  was present twice in the file.
- `.project`: removed the committed Eclipse IDE project file (it was already
  listed in `.gitignore` but had been tracked before the rule was added).
- `bin/`: removed the empty committed directory.

## [1.1.4] - 2026-04-30

### Changed

- `build`: regenerate from updated templates to add test/staging integration,
  staging synopsis and argument validation improvements, provenance SHA sync,
  and `dev-latest` tag handling.
- `build`: add leading docstrings to generated helper functions.
- `test`: add regression coverage for scan and hardening fixes.

## [1.1.3] - 2026-04-20

### Added

- `build`: apply the generated Phase 3 build script.

### Fixed

- Scanning: bump Python to 3.14.1, add dive CI thresholds, and add a Grype
  ignore list.

## [1.1.2] - 2026-04-18

### Removed

- Release Please automation.

## [1.1.1] - 2026-04-18

### Changed

- `Dockerfile`: consolidate final-stage `RUN` layers to improve Dive
  efficiency.
- Documentation: add local-dev instructions forbidding direct PR merges.
- Dependencies: bump `python` to `3.14.0-alpine3.22`,
  `docker/build-push-action` to `v7`, `actions/checkout` to `v6`, and
  `hadolint/hadolint-action` to `v3.3.0`.

## [1.1.0] - 2026-04-16

### Fixed

- `Dockerfile`: remove `pip` from the final image to reduce CVE surface.

### Changed

- CI: replace legacy workflows with shared workflow delegation, standard CI,
  build caching, pinned GitHub Actions SHAs, Dependabot scanning, semver tag
  sub-tags, release automation, and shellcheck auto-discovery.
- Image metadata: add OCI labels and embedded build metadata.
- Testing: standardize on Bats, add full test-suite coverage, correct image
  metadata tests, and make `--advise`/`--cache` parsing case-insensitive.
- Documentation: add `CLAUDE.md`, `CONTRIBUTING.md`, and `SECURITY.md`, and
  clean up `README.md`.
- Base image: pin `python:3.13.7-alpine3.22` and add Dependabot Docker
  tracking.

## [1.0.5] - 2026-02-23

### Changed

- GitHub workflows: derive the image name from the repository instead of a
  hardcoded value.
- Build pipeline: add Docker Scout and optional Dive advisements.
- Code, docs, and tests: address review findings and align the local build
  procedure with the CI pipeline.

## [1.0.4] - 2026-02-22

### Fixed

- Semver handling and Docker push workflow bugs.
- Version-tag formatting by removing the leading `v` from semver tags.
- Security documentation and version-pinning side-effect test failures.

### Changed

- Build/test workflow: add the standard build script, more test cases,
  multi-architecture builds, SBOM and provenance support, and supporting QEMU,
  Buildx, `yamlint`, and `actionlint` fixes.

## [1.0.3] - 2026-02-22

### Changed

- Code cleanup focused on security and correctness.
- CI, OCI labels, test suite, and documentation improvements.

## [1.0.2] - 2026-02-20

### Fixed

- Address Trivy-reported CVEs by updating `pip`.
- Fix copy/paste errors in the build command.

### Changed

- Add GitHub workflows for building and pushing to Docker Hub.
- Apply code review follow-up changes.
- Add project-wide expectations for GitHub Copilot.

## [1.0.1] - 2025-09-12

### Changed

- Adopt Docker's Python containerization pattern.
- Improve `shellcheck` and `pylint` hygiene.
- Ignore Eclipse project files.
- Add AGPL copyright text and fix copyright notices.

## [1.0.0] - 2025-07-26

### Added

- Initial 1.0.0 release.

---

## [0.1.0] — Initial release

### Added

- Containerized JCS (RFC 8785) JSON canonicalization via the Python `jcs`
  library.
- `PRETTIFY` / `PRETTY_PRINT` env vars to re-format canonical output with
  `jq`.
- `INDENT` env var (default `2`) for configurable indentation depth.
- `DEBUG` env var to enable shell `xtrace`/`verbose` inside the entrypoint.
- Non-root container user (`canonicalize-json`, UID 10001).
- OCI standard labels (`org.opencontainers.image.*`) and `APP_*` runtime
  env vars embedding build metadata.
- Multi-platform image support (`linux/amd64`, `linux/arm64`).
- SBOM and SLSA provenance attestations on published images.
- GitHub Actions CI/CD pipeline (lint → build → test + scan → push).
- `build` script with hadolint, Trivy, and optional Docker Scout scanning.
- Integration test suite (`test/bin/canonicalize`, `test/bin/prettify`,
  `test/bin/image-structure`, `test/bin/env-metadata`).

[Unreleased]: https://github.com/1121citrus/canonicalize-json/compare/v1.3.1...HEAD
[1.3.1]: https://github.com/1121citrus/canonicalize-json/compare/v1.3.0...v1.3.1
[1.3.0]: https://github.com/1121citrus/canonicalize-json/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/1121citrus/canonicalize-json/compare/v1.1.9...v1.2.0
[1.1.9]: https://github.com/1121citrus/canonicalize-json/compare/v1.1.8...v1.1.9
[1.1.8]: https://github.com/1121citrus/canonicalize-json/compare/v1.1.7...v1.1.8
[1.1.7]: https://github.com/1121citrus/canonicalize-json/compare/v1.1.6...v1.1.7
[1.1.6]: https://github.com/1121citrus/canonicalize-json/compare/v1.1.5...v1.1.6
[1.1.5]: https://github.com/1121citrus/canonicalize-json/compare/v1.1.4...v1.1.5
[1.1.4]: https://github.com/1121citrus/canonicalize-json/compare/v1.1.3...v1.1.4
[1.1.3]: https://github.com/1121citrus/canonicalize-json/compare/v1.1.2...v1.1.3
[1.1.2]: https://github.com/1121citrus/canonicalize-json/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/1121citrus/canonicalize-json/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/1121citrus/canonicalize-json/compare/1.0.5...v1.1.0
[1.0.5]: https://github.com/1121citrus/canonicalize-json/compare/1.0.4...1.0.5
[1.0.4]: https://github.com/1121citrus/canonicalize-json/compare/1.0.3...1.0.4
[1.0.3]: https://github.com/1121citrus/canonicalize-json/compare/1.0.2...1.0.3
[1.0.2]: https://github.com/1121citrus/canonicalize-json/compare/1.0.1...1.0.2
[1.0.1]: https://github.com/1121citrus/canonicalize-json/compare/1.0.0...1.0.1
[1.0.0]: https://github.com/1121citrus/canonicalize-json/releases/tag/1.0.0
