#!/bin/bash
set -euo pipefail

out="${1:?usage: scripts/make-signing-certificate.sh FOLDER_OUTSIDE_THE_REPOSITORY}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
repo="$(cd "$(dirname "$0")/.." && pwd)"
case "$out/" in "$repo"/*) echo "error: choose a folder outside the repository" >&2; exit 1 ;; esac
if [[ -e "$out/signing.p12" ]]; then
    echo "error: $out/signing.p12 already exists; a new certificate would make every user grant Accessibility again" >&2
    exit 1
fi

umask 077
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
password="$(openssl rand -hex 24)"
cat > "$work/openssl.cnf" <<'CNF'
[req]
distinguished_name = name
x509_extensions = signing
prompt = no
[name]
CN = Trackpad App Release Signing
[signing]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CNF
openssl req -x509 -newkey rsa:2048 -nodes -days 7300 -config "$work/openssl.cnf" \
    -keyout "$work/key.pem" -out "$work/cert.pem" 2> /dev/null
openssl pkcs12 -export -inkey "$work/key.pem" -in "$work/cert.pem" -out "$out/signing.p12" -passout "pass:$password"
base64 < "$out/signing.p12" | tr -d '\n' > "$out/SIGNING_CERTIFICATE.txt"
printf '%s' "$password" > "$out/SIGNING_PASSWORD.txt"
echo "Created in $out. Keep a backup and never commit it."

cd "$repo"
if gh secret set SIGNING_CERTIFICATE < "$out/SIGNING_CERTIFICATE.txt" && gh secret set SIGNING_PASSWORD < "$out/SIGNING_PASSWORD.txt"; then
    echo "Both secrets are saved in the GitHub repository."
else
    echo "The secrets were not saved. After signing in with gh, run inside the repository:" >&2
    echo "  gh secret set SIGNING_CERTIFICATE < \"$out/SIGNING_CERTIFICATE.txt\"" >&2
    echo "  gh secret set SIGNING_PASSWORD < \"$out/SIGNING_PASSWORD.txt\"" >&2
    exit 1
fi
