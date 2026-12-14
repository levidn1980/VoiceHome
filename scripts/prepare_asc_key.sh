#!/usr/bin/env bash
# Writes the App Store Connect API key from the Codemagic integration to /tmp/asc_key.json for fastlane.
set -euo pipefail
if [ -z "${APP_STORE_CONNECT_PRIVATE_KEY:-}" ]; then
  echo "ERROR: App Store Connect key not found. Check the integration name 'VoiceHome ASC Key'."
  exit 1
fi
python3 - <<'PY'
import json, os, re, textwrap
raw = os.environ["APP_STORE_CONNECT_PRIVATE_KEY"].strip()
# Codemagic can give a file reference instead of the key itself.
for prefix in ("@file:", "@env:"):
    if raw.startswith(prefix):
        ref = raw[len(prefix):]
        print("Key check: value is a", prefix, "reference")
        raw = open(os.path.expanduser(ref)).read() if prefix == "@file:" else os.environ[ref]
if os.path.isfile(os.path.expanduser(raw)):
    print("Key check: value is a file path")
    raw = open(os.path.expanduser(raw)).read()
if "PRIVATE KEY" not in raw and len(raw) < 150:
    safe = raw[:12] if raw[:1] in "@/~$" else "(hidden)"
    print("Key check: unexpected value, length", len(raw), "starts with", safe)
# Codemagic may store the key with literal "\n" or without line breaks.
raw = raw.replace("\\n", "\n").replace("\r", "")
body = re.sub(r"-----(BEGIN|END)[A-Z ]*-----", "", raw)
body = re.sub(r"\s+", "", body)
pem = "-----BEGIN PRIVATE KEY-----\n" + "\n".join(textwrap.wrap(body, 64)) + "\n-----END PRIVATE KEY-----\n"
print("Key check: base64 length", len(body), "(should be about 184)")
json.dump({
    "key_id": os.environ["APP_STORE_CONNECT_KEY_IDENTIFIER"].strip(),
    "issuer_id": os.environ["APP_STORE_CONNECT_ISSUER_ID"].strip(),
    "key": pem,
    "in_house": False,
}, open("/tmp/asc_key.json", "w"))
PY
ruby -ropenssl -rjson -e 'OpenSSL::PKey.read(JSON.parse(File.read("/tmp/asc_key.json"))["key"]); puts "Key check: OK, Ruby can read the key"'
