#!/usr/bin/env bash
# Build the site and publish it to srht.site.
# Usage: ./publish.sh              build in the Nix container + publish
#        PUBLISH=0 ./publish.sh    build site.tar.gz only
#        BUILDER=nix ./publish.sh  build with nix-build instead of Docker
set -euo pipefail

DOMAIN="${DOMAIN:-hicksca.dev}"
IMAGE="${IMAGE:-hicksca.dev}"
PUBLISH="${PUBLISH:-1}"
BUILDER="${BUILDER:-docker}"

cd "$(dirname "$0")"

case "$BUILDER" in
  docker)
    docker build -t "$IMAGE" .
    docker run --rm --entrypoint tar "$IMAGE" -C /app/www/ --mode=u+w -czf - . > site.tar.gz
    ;;
  nix)
    site="$(nix-build -A site --no-out-link)"
    tar -C "$site" --mode=u+w -czf site.tar.gz .
    ;;
  *)
    echo "unknown BUILDER=$BUILDER, expected docker or nix" >&2
    exit 1
    ;;
esac

if ! tar -tzf site.tar.gz | grep -qx './index.html'; then
  echo "site.tar.gz has no index.html, not publishing" >&2
  exit 1
fi

if [ "$PUBLISH" = "1" ]; then
  hut pages publish -d "$DOMAIN" site.tar.gz
else
  echo "built site.tar.gz (PUBLISH=0, skipped publish)"
fi
