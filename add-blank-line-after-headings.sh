# This script updates .adoc files passed in o add a blank line after a "=" heading
# This was generated with the help of ChatGPT
# This accepts the input of which files to check and update
# Known limitation: This does NOT check recursively in assembly subdirectories. Ensure you run it on subdirectories as well.

#!/usr/bin/env bash
set -euo pipefail

# Usage:
#   ./insert-blank-after-headings.sh file1.adoc file2.adoc ...
# Example with find:
#   find . -name "*.adoc" -print0 | xargs -0 ./insert-blank-after-headings.sh

if [ $# -eq 0 ]; then
  echo "Usage: $0 file1.adoc [file2.adoc ...]" >&2
  exit 1
fi

for file in "$@"; do
  [ -f "$file" ] || { echo "Skipping non-file: $file" >&2; continue; }

  tmp="${file}.tmp.$$"

  # Use perl to do the transformation on the whole file (safer for newline handling).
  # Explanation of the regex:
  #  - ^([=]+[ \t]*[^=\s].*?)  : a line that begins with one or more '=', optional spaces,
  #                              then at least one non-'=' non-space character (title text)
  #  - \r?\n                  : the newline after that title line (supports CRLF)
  #  - (?=[ \t]*\S)           : lookahead asserts the next line contains a non-space character
  #                              (i.e., next line is not empty / not only whitespace)
  # The replacement inserts an extra "\n" (blank line) between the title and the following line.
  perl -0777 -pe 's/^([=]+[ \t]*[^=\s].*?)\r?\n(?=[ \t]*\S)/$1\n\n/gm' -- "$file" > "$tmp"

  # Only overwrite the file if the content changed. This preserves existing final-newline behavior.
  if ! cmp -s -- "$file" "$tmp"; then
    mv -- "$tmp" "$file"
    echo "Updated: $file"
  else
    rm -- "$tmp"
    echo "Unchanged: $file"
  fi
done
