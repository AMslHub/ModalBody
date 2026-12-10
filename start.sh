#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
make build/ModalBody
exec ./build/ModalBody "$@"
