#!/usr/bin/env bats
# test/02-canonicalize.bats — test canonicalize-json canonicalize mode.
#
# Copyright (C) 2025 James Hanlon [mailto:jim@hanlonsoftware.com]
# SPDX-License-Identifier: AGPL-3.0-or-later

setup() {
    IMAGE="${IMAGE:-1121citrus/canonicalize-json:latest}"
    export IMAGE
}

@test "sorts nested object keys" {
    local input='{"z":{"dec":"122","hex":"7A","oct":"172"},"1":{"hex":"31","oct":"61","dec":"49"},"A":{"hex":"41", "dec":"65","oct":"101"}}'
    local expected='{"1":{"dec":"49","hex":"31","oct":"61"},"A":{"dec":"65","hex":"41","oct":"101"},"z":{"dec":"122","hex":"7A","oct":"172"}}'
    local actual
    actual=$(printf '%s' "${input}" | docker run -i --rm -e DEBUG=false "${IMAGE}")
    echo "expected: ${expected}"
    echo "     got: ${actual}"
    [ "${actual}" = "${expected}" ]
}

@test "preserves primitives and arrays" {
    local input='{"b":true,"a":null,"c":[3,2,1],"d":"text"}'
    local expected='{"a":null,"b":true,"c":[3,2,1],"d":"text"}'
    local actual
    actual=$(printf '%s' "${input}" | docker run -i --rm -e DEBUG=false "${IMAGE}")
    echo "expected: ${expected}"
    echo "     got: ${actual}"
    [ "${actual}" = "${expected}" ]
}

@test "rejects invalid JSON with non-zero exit and error message" {
    local input='{"a":}'
    local actual
    local status
    actual=$(printf '%s' "${input}" | docker run -i --rm -e DEBUG=false "${IMAGE}" 2>&1) && status=0 || status=$?
    echo "status: ${status}"
    echo "output: ${actual}"
    [ "${status}" -ne 0 ]
    [[ "${actual}" == *"Invalid JSON input"* ]]
}

# Canonicalize stdin with the image under test.
# Args:
#   $1 - JSON input
# Returns:
#   The image's status; canonical JSON on stdout, errors on stderr
canonicalize() {
    printf '%s' "$1" | docker run -i --rm -e DEBUG=false "${IMAGE}"
}

@test "an exact large integer takes its canonical double form" {
    run canonicalize '{"n":1152921504606846976}'
    [ "${status}" -eq 0 ]
    [ "${output}" = '{"n":1152921504606847000}' ]
}

@test "the canonical form of a large double canonicalizes to itself" {
    run canonicalize '{"n":1152921504606847000,"m":-1152921504606847000}'
    [ "${status}" -eq 0 ]
    [ "${output}" = '{"m":-1152921504606847000,"n":1152921504606847000}' ]
}

@test "canonical output canonicalizes to itself" {
    local input='{"b":[1e21,10000000000000000000000,0.1,-0,2],"a":9007199254740992}'
    local once twice
    once=$(canonicalize "${input}")
    twice=$(canonicalize "${once}")
    echo "once:  ${once}"
    echo "twice: ${twice}"
    [ "${once}" = '{"a":9007199254740992,"b":[1e+21,1e+22,0.1,0,2]}' ]
    [ "${twice}" = "${once}" ]
}

@test "rejects an integer that no double represents without loss" {
    run canonicalize '{"n":9007199254740993}'
    [ "${status}" -eq 1 ]
    [[ "${output}" == "Canonicalization failed: "*9007199254740993* ]]
    [[ "${output}" != *Traceback* ]]
}

@test "rejects an integer beyond the double range without a traceback" {
    run canonicalize "{\"n\":1$(printf '0%.0s' $(seq 1 400))}"
    [ "${status}" -eq 1 ]
    [[ "${output}" == "Canonicalization failed: "*"double range"* ]]
    [[ "${output}" != *Traceback* ]]
}

@test "rejects a string holding a lone surrogate" {
    run canonicalize '{"s":"\ud800"}'
    [ "${status}" -eq 1 ]
    [[ "${output}" == "Canonicalization failed: "*surrogate* ]]
    [[ "${output}" != *Traceback* ]]
}
