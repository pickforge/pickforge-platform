#!/bin/sh
# https://pickforge.dev/review-tutor/install.sh
set -eu

install_review_tutor() (
  case "$(uname -s)" in
    Linux) os=linux ;;
    Darwin) os=darwin ;;
    *) echo "Review Tutor requires Linux or macOS. Use install.ps1 on Windows." >&2; exit 1 ;;
  esac
  case "$(uname -m)" in
    x86_64|amd64) cpu=x64 ;;
    arm64|aarch64) cpu=arm64 ;;
    *) echo "Unsupported Review Tutor architecture: $(uname -m)" >&2; exit 1 ;;
  esac
  asset=review-tutor-$os-$cpu
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  get() {
    curl -fsSL --proto '=https' --proto-redir '=https' --connect-timeout 15 --speed-limit 1024 --speed-time 60 "$1" -o "$2"
  }
  page=1
  while :; do
    get "https://api.github.com/repos/pickforge/pickforge-platform/releases?per_page=100&page=$page" "$tmp/releases"
    if command -v jq >/dev/null 2>&1; then
      tag=$(jq -r 'length as $count | [.[] | select(.draft == false and .prerelease == false)
        | .tag_name | select(test("^v-review-tutor-[0-9]+[.][0-9]+[.][0-9]+$"))]
        | sort_by(ltrimstr("v-review-tutor-") | split(".") | map(tonumber)) | last // (if $count == 100 then "next" else empty end)' "$tmp/releases")
    elif command -v perl >/dev/null 2>&1; then
      tag=$(perl -MJSON::PP -0777 -ne '
        my $releases = decode_json($_);
        my @tags = grep { /^v-review-tutor-\d+\.\d+\.\d+$/ }
          map { $_->{tag_name} } grep { !$_->{draft} && !$_->{prerelease} } @$releases;
        sub key { my @v = $_[0] =~ /([0-9]+)/g; return sprintf("%010d%010d%010d", @v) }
        print +(sort { key($b) cmp key($a) } @tags)[0] // (@$releases == 100 ? "next" : "");
      ' "$tmp/releases")
    else
      echo "Install jq or Perl with JSON::PP to read the release list." >&2
      exit 1
    fi
    [ "$tag" = next ] || break
    page=$((page + 1))
  done
  if [ -z "$tag" ]; then
    echo "No published Review Tutor release found." >&2
    exit 1
  fi
  url="https://github.com/pickforge/pickforge-platform/releases/download/$tag/$asset"
  get "$url.sha256" "$tmp/checksum"
  get "$url" "$tmp/$asset"
  cd "$tmp"
  if command -v sha256sum >/dev/null 2>&1; then
    digest=$(sha256sum "$asset")
  else
    digest=$(shasum -a 256 "$asset")
  fi
  if [ "$digest" != "$(cat checksum)" ]; then
    echo "Review Tutor SHA-256 mismatch." >&2
    exit 1
  fi
  chmod 755 "$asset"
  if [ "$(./"$asset" --version)" != "${tag#v-review-tutor-}" ]; then
    echo "Review Tutor version mismatch." >&2
    exit 1
  fi
  "./$asset" --install
)
install_review_tutor
