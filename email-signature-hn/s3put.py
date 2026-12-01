#!/usr/bin/env python3
"""PUT un fichier sur OVH S3 (GRA) avec ACL public-read, signature AWS SigV4 (stdlib only).

Usage: s3put.py <fichier_local> <bucket> <cle_objet>
"""
import sys, os, json, hashlib, hmac, datetime, urllib.request, urllib.error

CREDS = os.environ.get("S3_CREDS", "/tmp/s3creds.json")  # JSON {"access": "...", "secret": "..."}
REGION, SERVICE, HOST = "gra", "s3", "{bucket}.s3.gra.io.cloud.ovh.net"


def sign(key, msg):
    return hmac.new(key, msg.encode(), hashlib.sha256).digest()


def signing_key(secret, datestamp):
    k = sign(("AWS4" + secret).encode(), datestamp)
    k = sign(k, REGION)
    k = sign(k, SERVICE)
    return sign(k, "aws4_request")


def put(local_path, bucket, key, acl="public-read", content_type="image/png"):
    c = json.load(open(CREDS))
    access, secret = c["access"], c["secret"]
    host = HOST.format(bucket=bucket)
    body = open(local_path, "rb").read()
    payload_hash = hashlib.sha256(body).hexdigest()

    now = datetime.datetime.now(datetime.timezone.utc)
    amzdate = now.strftime("%Y%m%dT%H%M%SZ")
    datestamp = now.strftime("%Y%m%d")

    canonical_uri = "/" + "/".join(urllib.parse.quote(p, safe="") for p in key.split("/"))
    canonical_headers = (
        f"content-type:{content_type}\n"
        f"host:{host}\n"
        f"x-amz-acl:{acl}\n"
        f"x-amz-content-sha256:{payload_hash}\n"
        f"x-amz-date:{amzdate}\n"
    )
    signed_headers = "content-type;host;x-amz-acl;x-amz-content-sha256;x-amz-date"
    canonical_request = f"PUT\n{canonical_uri}\n\n{canonical_headers}\n{signed_headers}\n{payload_hash}"

    scope = f"{datestamp}/{REGION}/{SERVICE}/aws4_request"
    string_to_sign = (
        "AWS4-HMAC-SHA256\n"
        f"{amzdate}\n{scope}\n"
        f"{hashlib.sha256(canonical_request.encode()).hexdigest()}"
    )
    signature = hmac.new(signing_key(secret, datestamp), string_to_sign.encode(), hashlib.sha256).hexdigest()

    req = urllib.request.Request(
        f"https://{host}{canonical_uri}", data=body, method="PUT",
        headers={
            "Content-Type": content_type,
            "Host": host,
            "x-amz-acl": acl,
            "x-amz-content-sha256": payload_hash,
            "x-amz-date": amzdate,
            "Authorization": (
                f"AWS4-HMAC-SHA256 Credential={access}/{scope}, "
                f"SignedHeaders={signed_headers}, Signature={signature}"
            ),
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return r.status, r.headers.get("ETag", "")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()[:400]


if __name__ == "__main__":
    import urllib.parse
    status, info = put(sys.argv[1], sys.argv[2], sys.argv[3])
    print(f"HTTP {status} {info}")
