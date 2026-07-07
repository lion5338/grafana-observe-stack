#!/usr/bin/env sh
set -eu

LOCAL_DIR="${LOCAL_DIR:-tempo-data}"
NODE_DIR="${NODE_DIR:-/data/tempo}"

mkdir -p "$LOCAL_DIR"

if command -v cygpath >/dev/null 2>&1; then
  SOURCE_DIR="$(cygpath -am "$LOCAL_DIR")"
elif pwd -W >/dev/null 2>&1; then
  SOURCE_DIR="$(cd "$LOCAL_DIR" && pwd -W)"
else
  SOURCE_DIR="$(cd "$LOCAL_DIR" && pwd)"
fi

echo "Mounting local folder into Minikube node:"
echo "  local: $SOURCE_DIR"
echo "  node:  $NODE_DIR"
echo
echo "Keep this terminal open while Tempo is running."
echo "Press Ctrl+C to stop the mount."
echo

minikube mount "$SOURCE_DIR:$NODE_DIR"
