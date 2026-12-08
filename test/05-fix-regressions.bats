#!/usr/bin/env bats
# test/05-fix-regressions.bats — regression checks for bug-fix commits.
#
# Copyright (C) 2026 James Hanlon [mailto:jim@hanlonsoftware.com]
# SPDX-License-Identifier: AGPL-3.0-or-later

setup() {
    REPO_ROOT="${BATS_TEST_DIRNAME}/.."
    DOCKERFILE="${REPO_ROOT}/Dockerfile"
    GRYPE_CONFIG="${REPO_ROOT}/.grype.yaml"
    DIVE_CONFIG="${REPO_ROOT}/.dive-ci"
}

@test ".grype.yaml gates failures at high severity" {
    run grep -F 'fail-on-severity: "high"' "${GRYPE_CONFIG}"
    [ "$status" -eq 0 ]
}

@test "Dockerfile removes pip from final image" {
    run grep -F 'python -m pip uninstall -y pip' "${DOCKERFILE}"
    [ "$status" -eq 0 ]
}

@test "Dockerfile pins python 3.15.2 in both stages" {
    run grep -c '^FROM python:3\.15\.2-alpine3\.24' "${DOCKERFILE}"
    [ "$status" -eq 0 ]
    [ "$output" -eq 2 ]
}

@test "Dockerfile requires zlib 1.4 or later in final image" {
    run grep -F '"zlib>=1.4-r0"' "${DOCKERFILE}"
    [ "$status" -eq 0 ]
}

@test "Dockerfile does not pull packages from Alpine edge" {
    run grep -F -- '--repository=https://dl-cdn.alpinelinux.org/alpine/edge' "${DOCKERFILE}"
    [ "$status" -eq 1 ]
}

@test "Dockerfile verifies installed musl version" {
    run grep -F "apk info -v --installed musl | grep -qxF 'musl-1.2.6-r3'" \
        "${DOCKERFILE}"
    [ "$status" -eq 0 ]
}

@test "Dockerfile rebuilds python runtime deps without libsqlite3" {
    run grep -F "grep -v '^so:libsqlite3\\.'" "${DOCKERFILE}"
    [ "$status" -eq 0 ]
    run grep -F 'apk del --no-cache .python-rundeps' "${DOCKERFILE}"
    [ "$status" -eq 0 ]
}

@test "Dockerfile fails the build if sqlite-libs remains installed" {
    run grep -F '! apk info --installed sqlite-libs' "${DOCKERFILE}"
    [ "$status" -eq 0 ]
}

@test ".dive-ci defines explicit lowestEfficiency threshold" {
    run grep -F 'lowestEfficiency: 0.82' "${DIVE_CONFIG}"
    [ "$status" -eq 0 ]
}

@test ".dive-ci disables highestWastedBytes threshold" {
    run grep -F 'highestWastedBytes: disabled' "${DIVE_CONFIG}"
    [ "$status" -eq 0 ]
}
