#!/bin/bash
# Run from the project root. Pass Flutter options such as -d "iPhone 17".
flutter_args=(flutter run "$@")
if [[ -t 0 && -t 1 ]]; then
  # Keep Flutter's hot reload keys available while filtering its output on macOS.
  flutter_args=(/usr/bin/script -q /dev/null "${flutter_args[@]}")
fi

"${flutter_args[@]}" 2>&1 | /usr/bin/grep --line-buffered -Ev '\[ERROR:flutter/lib/ui/window/platform_configuration\.cc\([0-9]+\)\] Reported frame time is older than the last one; clamping\. [0-9]+ < [0-9]+ ~= [0-9]+[[:space:]]*$'
exit "${PIPESTATUS[0]}"
