# canonicalize-json

[![CI](https://github.com/1121citrus/canonicalize-json/actions/workflows/ci.yml/badge.svg)](https://github.com/1121citrus/canonicalize-json/actions/workflows/ci.yml)

A containerized [JCS (RFC 8785)](https://datatracker.ietf.org/doc/html/rfc8785) compliant JSON formatter, utilizing the [Python JCS](https://pypi.org/project/jcs) library.

**What is JCS / RFC 8785?**  JSON Canonicalization Scheme (JCS) produces a
deterministic, byte-for-byte identical serialization of any JSON value: object
keys are sorted by Unicode code-point order recursively, and all unnecessary
whitespace is removed.  The resulting byte sequence is suitable for hashing,
digital signing, content-addressable storage, and reproducible diffs of JSON
stored in version control.

The main author of the [Python JCS](https://pypi.org/project/jcs) library is
[Anders Rundgren](https://github.com/cyberphone). The original source code is at
[cyberphone/json-canonicalization](https://github.com/cyberphone/json-canonicalization/tree/master/python3)
including comprehensive test data.

## Contents

- [Prerequisites](#prerequisites)
- [Usage](#usage)
- [Configuration](#configuration)
- [Security considerations](#security-considerations)
- [Building](#building)
- [Testing](#testing)
- [CI/CD](#cicd)
- [Attributions and provenance](#attributions-and-provenance)

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/) (with
  [buildx](https://docs.docker.com/build/buildx/) for building images)
- Bash 4.0+ for running the test suite and build script

## Usage

`PRETTIFY` mode requires `jq` to be installed locally when running the helper
script directly outside Docker; the published container already includes it.

### Ordinary canonicalization

```sh
$ cat json | \
> tee >(sed 's/^/BEFORE: /' >/dev/stderr) | \
> docker run -i --rm 1121citrus/canonicalize-json:latest | \
> sed 's/^/AFTER: /'
BEFORE: {"z":{"o":"172","d":"122","h":"7A"},"1":{"h":"31","o":"61","d":"49"}}
AFTER: {"1":{"d":"49","h":"31","o":"61"},"z":{"d":"122","h":"7A","o":"172"}}
```

### Prettified canonicalization

```sh
$ cat json | \
> tee >(jq . | sed 's/^/BEFORE: /' >/dev/stderr) | \
> docker run -i --rm -e PRETTIFY=true 1121citrus/canonicalize-json:latest | \
> sed 's/^/AFTER: /'
BEFORE: {
BEFORE:   "z": {
BEFORE:     "o": "172",
BEFORE:     "d": "122",
BEFORE:     "h": "7A"
BEFORE:   },
BEFORE:   "1": {
BEFORE:     "h": "31",
BEFORE:     "o": "61",
BEFORE:     "d": "49"
BEFORE:   }
BEFORE: }
AFTER: {
AFTER:   "1": {
AFTER:     "d": "49",
AFTER:     "h": "31",
AFTER:     "o": "61"
AFTER:   },
AFTER:   "z": {
AFTER:     "d": "122",
AFTER:     "h": "7A",
AFTER:     "o": "172"
AFTER:   }
AFTER: }
```

### Numbers and errors

RFC 8785 treats every JSON number as an IEEE 754 double, and writes it in
the shortest form that reads back as the same double. Large integers
follow these rules:

| Input | Output | Why |
|---|---|---|
| `1152921504606846976` | `1152921504606847000` | The integer is exactly a double (2^60); the output is that double's canonical form |
| `1152921504606847000` | `1152921504606847000` | The input is already the canonical form, so canonical output is stable |
| `9007199254740993` | error | No double holds this value; the nearest one would change it |

The tool exits with status 1 and writes a message that starts with
`Canonicalization failed:` to standard error when the input holds:

- An integer that no double represents without loss, or one beyond the
  double range. To keep such a value, store it as a string.
- A string with a lone surrogate escape, such as `"\ud800"`.

Input that is not valid JSON exits with status 1 and a message that starts
with `Invalid JSON input:`.

## Configuration

| Variable | Default | Notes |
| --- | :---: | --- |
| `DEBUG` | `false` | If `true`, enables shell `xtrace` and `verbose` options inside the entrypoint script. |
| `PRETTIFY` | `false` | If `true`, re-formats the canonical JSON with `jq` for human readability. |
| `PRETTY_PRINT` | `false` | Synonym for `PRETTIFY`. |
| `INDENT` | `2` | Indentation width for `jq --indent` when prettifying. Valid range: `0`–`7`. Values outside this range cause `jq` to exit non-zero. |

## Security considerations

- **No secrets required:** This tool processes JSON via stdin/stdout and
  requires no authentication credentials or API keys.
- **Non-root execution:** The container runs as a non-privileged user
  (`canonicalize-json`, UID 10001).
- **No network access needed:** The container does not make network
  calls at runtime. Add `--network=none` for full isolation:

  ```bash
  echo '{"b":1,"a":2}' | docker run -i --rm --network=none 1121citrus/canonicalize-json:latest
  ```

- **Read-only root filesystem:** For hardened deployments, run with
  `--read-only --tmpfs /tmp`.  The container writes nothing to disk at runtime,
  so a read-only rootfs is fully compatible:

  ```bash
  echo '{"b":1,"a":2}' | docker run -i --rm --read-only --tmpfs /tmp 1121citrus/canonicalize-json:latest
  ```

- **Supply-chain integrity:** Python dependencies in `requirements.txt` are
  hash-pinned (`--require-hashes`).  The base image is pinned to a specific
  Python *and* Alpine minor version (e.g. `python:3.13.7-alpine3.22`) so the
  OS package set is reproducible across builds.
- **SBOM and provenance:** Published images carry an SPDX Software Bill of
  Materials and a SLSA Build Provenance Level 3 attestation, both stored as
  OCI referrers alongside the image manifest.

## Building

You need Docker and Bash (any version from 3.2, the macOS default).
`./build` runs a local equivalent of CI: it lints, builds, tests, and
scans the image. It does not publish anything.

```bash
./build                      # image tagged dev-<git-short-sha>
./build --version x.y.z      # image tagged x.y.z
./build --dry-run            # print every command without running it
./build --help               # every option
```

`./build` and the files in `lib/citrus-build/` are the vendored citrus
build library, copied from
[shared-github-workflows](https://github.com/1121citrus/shared-github-workflows).
Do not edit them: change [`build.conf`](build.conf), this repository's
settings, instead. [`lib/citrus-build/README.md`](lib/citrus-build/README.md)
describes every setting and option.

The build will:

1. Lint the Dockerfile with [hadolint](https://github.com/hadolint/hadolint),
   the shell scripts with [ShellCheck](https://github.com/koalaman/shellcheck),
   and the Markdown files with markdownlint.
2. Build the image for the host platform into the local Docker daemon,
   tagged `1121citrus/canonicalize-json:VERSION` and `:latest` (and
   `:dev-latest` for a build without `--version`).
3. Run `test/run-all` against the image.
4. Scan the image with [Trivy](https://github.com/aquasecurity/trivy),
   [Grype](https://github.com/anchore/grype), and
   [Docker Scout](https://docs.docker.com/scout/). A HIGH or CRITICAL
   vulnerability reported by any of them fails the build, after all
   three have reported. Trivy reports only vulnerabilities that have a
   fix; `.grype.yaml` lists the findings Grype accepts.
5. Fail while this repository has an open Dependabot pull request, as
   CI does: apply the update, or close the pull request when it is
   superseded or declined. The check asks `api.github.com`, with
   `GH_TOKEN` when it is set.

The stages run in a toolchain container, so the host needs no other
tools. Docker Scout runs on the host afterwards, because it needs the
Scout CLI plugin and your Docker login; without the plugin, Scout is
reported as skipped and the build goes on.

Images are published by the CI pipeline for version tags (see
[Tagging strategy](#tagging-strategy)), never by `./build`.

## Testing

All tests require a built Docker image. Build first, then run:

```bash
./build
./test/run-all
```

Individual test files can also be run directly:

| Test file | What it validates |
| --- | --- |
| `test/01-build.bats` | Build script CLI option coverage |
| `test/02-canonicalize.bats` | Key sorting, primitives, arrays, scalars, deep nesting, Unicode key order, invalid/empty input rejection |
| `test/03-prettify.bats` | `PRETTIFY`/`PRETTY_PRINT` env vars, `INDENT` values 0–7, default compact output |
| `test/04-image-metadata.bats` | OCI image labels and build-arg wiring (static Dockerfile analysis) |
| `test/05-fix-regressions.bats` | Regression checks for bug-fix commits |

## CI/CD

GitHub Actions runs on every push to `main`/`master`/`staging` and on pull
requests.  The pipeline is defined in [`.github/workflows/ci.yml`](.github/workflows/ci.yml).

| Stage | What it does |
| --- | --- |
| **lint** | hadolint on Dockerfile; shellcheck on all shell scripts and tests |
| **build** | Builds the Docker image and uploads it as a workflow artifact |
| **test** | Downloads the artifact and runs `test/run-all` |
| **scan** | Trivy vulnerability scan — fails on fixable HIGH/CRITICAL CVEs |
| **push** | Multi-platform build + push to Docker Hub (version tags, `main`/`master`, and `staging` only) |

### Required repository secrets

| Secret | Description |
| --- | --- |
| `DOCKERHUB_USERNAME` | Docker Hub username |
| `DOCKERHUB_TOKEN` | Docker Hub [access token](https://docs.docker.com/security/for-developers/access-tokens/) |

### Tagging strategy

| Trigger | Image tag(s) |
| --- | --- |
| Push to `main` / `master` | `:edge` |
| Push to `staging` | `:staging-YYYY.MM.DD.HHMMSS`, `:staging` |
| Version tag `v1.2.3` | `:1.2.3`, `:latest` |

## Attributions and provenance

| Component | Author / Source | License |
| --- | --- | --- |
| `canonicalize-json` (this project) | [Jim Hanlon](https://github.com/1121citrus) | AGPL-3.0-or-later |
| [jcs](https://pypi.org/project/jcs) Python library | [Anders Rundgren](https://github.com/cyberphone) / [cyberphone/json-canonicalization](https://github.com/cyberphone/json-canonicalization) | Apache-2.0 |
| [RFC 8785](https://datatracker.ietf.org/doc/html/rfc8785) specification | IETF | — |
| [Python](https://python.org) runtime | Python Software Foundation | PSF |
| [jq](https://jqlang.github.io/jq/) | Stephen Dolan et al. | MIT |
| [Alpine Linux](https://alpinelinux.org) base image | Alpine Linux Team | Various (GPL-compatible) |

Build provenance and an SPDX SBOM are attached to every published image as OCI
referrers.  To inspect them:

```bash
# View the SBOM
docker buildx imagetools inspect 1121citrus/canonicalize-json:latest \
    --format '{{ json .SBOM.SPDX }}'

# View the provenance attestation
docker buildx imagetools inspect 1121citrus/canonicalize-json:latest \
    --format '{{ json .Provenance.SLSA }}'
```
