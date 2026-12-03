#!/usr/bin/env python3
"""Revokes the development certificates Xcode creates on the CI runner.

Each TestFlight run starts on a clean runner, so automatic signing with the App Store Connect key
makes a new Apple Development certificate named "Created via API" for the archive. Its private key
is thrown away with the runner, and the account stops creating certificates after about ten.
The upload itself is signed by Apple's cloud-managed distribution certificate, which is left alone,
as are the certificates people made on their own Macs (they carry the person's name).

Usage: revoke-ci-certificates.py <AuthKey.p8>  (ASC_KEY_ID and ASC_ISSUER_ID in the environment)
"""

import base64
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request

API = "https://api.appstoreconnect.apple.com/v1"
CI_NAME = "Created via API"
DEVELOPMENT = {"DEVELOPMENT", "IOS_DEVELOPMENT"}


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def der_to_raw(der: bytes) -> bytes:
    """ES256 in a JWT is r||s, 32 bytes each; openssl writes an ASN.1 SEQUENCE of two INTEGERs."""
    if der[0] != 0x30:
        raise ValueError("not a DER signature")
    i = 2 if der[1] < 0x80 else 2 + (der[1] & 0x7F)
    parts = []
    for _ in range(2):
        if der[i] != 0x02:
            raise ValueError("not a DER integer")
        n = der[i + 1]
        parts.append(der[i + 2 : i + 2 + n].lstrip(b"\x00").rjust(32, b"\x00"))
        i += 2 + n
    return b"".join(parts)


def token(key_path: str, key_id: str, issuer: str) -> str:
    now = int(time.time())
    head = b64url(json.dumps({"alg": "ES256", "kid": key_id, "typ": "JWT"}).encode())
    body = b64url(
        json.dumps({"iss": issuer, "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"}).encode()
    )
    signing = f"{head}.{body}".encode()
    der = subprocess.run(
        ["openssl", "dgst", "-sha256", "-sign", key_path],
        input=signing,
        capture_output=True,
        check=True,
    ).stdout
    return f"{head}.{body}.{b64url(der_to_raw(der))}"


def call(method: str, url: str, jwt: str):
    request = urllib.request.Request(url, method=method, headers={"Authorization": f"Bearer {jwt}"})
    with urllib.request.urlopen(request, timeout=30) as response:
        data = response.read()
    return json.loads(data) if data else None


def is_ci_development(cert: dict) -> bool:
    a = cert.get("attributes", {})
    return a.get("certificateType") in DEVELOPMENT and CI_NAME in (a.get("name"), a.get("displayName"))


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__, file=sys.stderr)
        return 2
    jwt = token(sys.argv[1], os.environ["ASC_KEY_ID"], os.environ["ASC_ISSUER_ID"])
    certs, url = [], f"{API}/certificates?filter[certificateType]=DEVELOPMENT,IOS_DEVELOPMENT&limit=200"
    while url:
        page = call("GET", url, jwt)
        certs += page["data"]
        url = page.get("links", {}).get("next")
    targets = [c for c in certs if is_ci_development(c)]
    print(f"{len(certs)} development certificates, {len(targets)} named {CI_NAME!r} to revoke")
    if not targets:
        # Automatic signing made one for this run's archive; none means the name no longer matches.
        print(f"::warning::No development certificate named {CI_NAME!r}; check the account's list")
    for c in targets:
        call("DELETE", f"{API}/certificates/{c['id']}", jwt)
        print(f"revoked {c['id']} (expires {c['attributes'].get('expirationDate', '?')})")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (urllib.error.URLError, subprocess.CalledProcessError, KeyError, ValueError) as e:
        # The upload has already succeeded or failed on its own; a cleanup failure only warns.
        print(f"::warning::Could not revoke the CI certificates: {type(e).__name__} {getattr(e, 'code', '')}")
        sys.exit(0)
