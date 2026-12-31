#!/usr/bin/env python3
"""Verify the APK cryptographically and require every signing-certificate digest
to match our permanent identity. Handles legacy and scheme-specific apksigner
output without confusing public-key or source-stamp digests with APK signers.
"""
import os
import re
import subprocess
import sys


def normalize(digest):
    normalized = digest.strip().replace(":", "").lower()
    if not re.fullmatch(r"[0-9a-f]{64}", normalized):
        raise ValueError("Invalid SHA-256 certificate fingerprint")
    return normalized


def signing_fingerprints(output):
    fingerprints = []
    for line in output.splitlines():
        match = re.fullmatch(r"\s*(.*?)\s+certificate SHA-256 digest:\s*(.*?)\s*", line)
        if not match:
            continue
        label, digest = match.groups()
        # Source stamps attest distribution, not the application's signing identity.
        if label.lower().startswith(("source stamp", "sourcestamp")):
            continue
        if "signer" not in label.lower():
            raise ValueError(f"Unrecognized certificate label: {label}")
        fingerprints.append(normalize(digest))
    if not fingerprints:
        raise ValueError("No APK signing certificate fingerprint found")
    return set(fingerprints)


def verify_output(output, expected):
    expected = normalize(expected)
    if signing_fingerprints(output) != {expected}:
        raise ValueError("APK signing certificate mismatch")
    return expected


def main():
    if len(sys.argv) != 3:
        print("Usage: verify_android_signature.py APKSIGNER APK", file=sys.stderr)
        return 2
    try:
        expected = normalize(os.environ.get("CERT_SHA256", ""))
        # A successful signature verification is mandatory before parsing any digest.
        result = subprocess.run(
            [sys.argv[1], "verify", "--verbose", "--print-certs", sys.argv[2]],
            check=True, text=True, stdout=subprocess.PIPE,
        )
        try:
            print(verify_output(result.stdout, expected))
        except ValueError:
            # Output contains public certificate information only, useful when
            # tooling changes format or an unexpected signing identity is used.
            print(result.stdout, file=sys.stderr)
            raise
    except (ValueError, subprocess.CalledProcessError, OSError) as exc:
        print(f"Signature verification failed: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
