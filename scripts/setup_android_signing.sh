#!/usr/bin/env bash
# Run on the repository owner's own trusted computer, not on a CI runner.
set -euo pipefail
umask 077

repo=hawktocomet/Fladder
key_dir="${XDG_DATA_HOME:-$HOME/.local/share}/fladder-lite-signing"
key_file="$key_dir/keystore.jks"
password_file="$key_dir/password"
fingerprint_file="$key_dir/certificate.sha256"
alias_name=fladder-lite

for tool in gh keytool openssl base64 sha256sum; do
  command -v "$tool" >/dev/null || { echo "Required tool not installed: $tool" >&2; exit 1; }
done

if ! gh auth status --hostname github.com >/dev/null 2>&1; then
  gh auth login --hostname github.com --git-protocol https --web
fi

# Query names only. Never fetch or print credentials.
remote_names="$(gh secret list --repo "$repo" --json name --jq '.[].name')"
has_secret() { grep -Fxq "$1" <<<"$remote_names"; }
secrets=(FLADDER_SIGNING_KEYSTORE FLADDER_SIGNING_PASSWORD FLADDER_SIGNING_CERT_SHA256)
existing=0
for name in "${secrets[@]}"; do
  if has_secret "$name"; then existing=$((existing + 1)); fi
done

if [[ "$existing" -eq 3 ]]; then
  echo "All three signing secrets are already configured; nothing was overwritten."
  if [[ ! -s "$key_file" || ! -s "$password_file" ]]; then
    echo "WARNING: local signing backup missing from $key_dir. Recover it before changing any secrets."
  else
    echo "Local signing backup: $key_dir"
  fi
  exit 0
fi

mkdir -p -- "$key_dir"
chmod 700 "$key_dir"
if [[ ! -e "$key_file" && ! -e "$password_file" ]]; then
  if [[ "$existing" -ne 0 ]]; then
    echo "Signing secrets already exist but the local key is missing. Refusing to generate a replacement." >&2
    exit 1
  fi
  # Stage a complete key/password pair so interrupted generation never replaces
  # an existing key. Keep the resulting files out of the source tree.
  temp_dir="$(mktemp -d "$key_dir/.generate.XXXXXXXX")"
  trap 'rm -rf -- "$temp_dir"; unset FLADDER_KEY_PASSWORD' EXIT
  openssl rand -hex 32 > "$temp_dir/password"
  export FLADDER_KEY_PASSWORD
  FLADDER_KEY_PASSWORD="$(cat "$temp_dir/password")"
  keytool -genkeypair -keystore "$temp_dir/keystore.jks" -storetype PKCS12 \
    -alias "$alias_name" -keyalg RSA -keysize 3072 -validity 10000 \
    -dname "CN=Fladder Lite, O=Fladder Lite" \
    -storepass:env FLADDER_KEY_PASSWORD -keypass:env FLADDER_KEY_PASSWORD
  mv -- "$temp_dir/password" "$password_file"
  mv -- "$temp_dir/keystore.jks" "$key_file"
elif [[ ! -s "$key_file" || ! -s "$password_file" ]]; then
  echo "Incomplete local signing backup. Recover both key and password before proceeding." >&2
  exit 1
fi

chmod 600 "$key_file" "$password_file"
export FLADDER_KEY_PASSWORD
FLADDER_KEY_PASSWORD="$(cat "$password_file")"
fingerprint="$(keytool -exportcert -keystore "$key_file" -alias "$alias_name" \
  -storepass:env FLADDER_KEY_PASSWORD | sha256sum | cut -d ' ' -f1)"
if [[ -s "$fingerprint_file" && "$(cat "$fingerprint_file")" != "$fingerprint" ]]; then
  echo "Local certificate fingerprint changed. Refusing to upload." >&2
  exit 1
fi
printf '%s\n' "$fingerprint" > "$fingerprint_file"
unset FLADDER_KEY_PASSWORD

# Upload only missing secrets (stdin avoids exposing secret values as CLI args).
# gh encrypts each repository secret locally before transmission.
if ! has_secret FLADDER_SIGNING_KEYSTORE; then
  base64 -w0 "$key_file" | gh secret set FLADDER_SIGNING_KEYSTORE --repo "$repo"
fi
if ! has_secret FLADDER_SIGNING_PASSWORD; then
  printf '%s' "$(cat "$password_file")" | gh secret set FLADDER_SIGNING_PASSWORD --repo "$repo"
fi
if ! has_secret FLADDER_SIGNING_CERT_SHA256; then
  printf '%s' "$(cat "$fingerprint_file")" | gh secret set FLADDER_SIGNING_CERT_SHA256 --repo "$repo"
fi
echo "Signing secrets configured for $repo."
echo "Public signing certificate SHA-256: $fingerprint"
echo "BACK UP this private directory securely: $key_dir"
echo "Never share its contents or regenerate the key for ordinary updates."
