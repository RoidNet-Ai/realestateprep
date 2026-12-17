#!/usr/bin/env bash
# Bank guard. Run this before pushing anything that touches assets/questions.
#
# It runs the one guard test with the repo's own Flutter toolchain, so it works
# in a repo whose CI does not run. Exit 0 means the bank carries no
# longest-answer tell; non-zero means it does, and the message names the item.
# The measured rate, the item count and the per-file counts are printed either
# way, by the test itself.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2

FLUTTER_BIN=${FLUTTER_BIN:-${FLUTTER:-}}
if [ -z "$FLUTTER_BIN" ]; then
  if command -v flutter >/dev/null 2>&1; then
    FLUTTER_BIN=$(command -v flutter)
  elif [ -x /tmp/fl/bin/flutter ]; then
    FLUTTER_BIN=/tmp/fl/bin/flutter
  else
    echo "check_bank: no flutter found. Set FLUTTER=/path/to/flutter and retry." >&2
    exit 2
  fi
fi

export CI=true FLUTTER_SUPPRESS_ANALYTICS=true

if [ ! -f .dart_tool/package_config.json ]; then
  if ! "$FLUTTER_BIN" pub get >/tmp/check_bank_pub.log 2>&1; then
    echo "check_bank: flutter pub get failed, see /tmp/check_bank_pub.log" >&2
    exit 2
  fi
fi

"$FLUTTER_BIN" test -r expanded test/longest_bias_test.dart
status=$?
if [ "$status" -ne 0 ]; then
  echo "check_bank: FAILED - the bank carries a longest-answer tell. Fix the item named above by lengthening a distractor into a real wrong mechanism; never shorten the key." >&2
  exit "$status"
fi
echo "check_bank: ok - bank guard passed"
