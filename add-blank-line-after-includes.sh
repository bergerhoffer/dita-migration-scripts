#!/usr/bin/env bash
# This script updates .adoc files passed in to add a blank line after an "include:" statement
# This was generated with the help of ChatGPT
# This accepts the input of which files to check and update
# Known limitation: This does NOT check recursively in assembly subdirectories. Ensure you run it on subdirectories as well.

set -euo pipefail
shopt -s nullglob

files=()

if [ $# -eq 0 ]; then
  echo "Usage: $0 file1.adoc [file2.adoc ...]" >&2
  exit 1
fi

# Gather files from args or find all .adoc
if [ "$#" -gt 0 ]; then
  for pat in "$@"; do
    matches=( $pat )
    if [ "${#matches[@]}" -eq 0 ]; then
      printf 'Warning: pattern %s matched no files\n' "$pat" >&2
      continue
    fi
    for f in "${matches[@]}"; do
      [ -f "$f" ] && files+=("$f")
    done
  done
else
  while IFS= read -r -d $'\0' f; do
    files+=("$f")
  done < <(find . -type f -name "*.adoc" -print0)
fi

if [ "${#files[@]}" -eq 0 ]; then
  printf 'No files to process.\n' >&2
  exit 0
fi

for file in "${files[@]}"; do
  tmpfile="$(mktemp)"

  # Detect if original file ends with a newline
  ends_with_newline=false
  if [ -s "$file" ]; then
    if [ "$(tail -c1 "$file" | od -An -t uC)" -eq 10 ]; then
      ends_with_newline=true
    fi
  fi

  # Process file. Ignore includes that are attribute file inclusions
  awk '
  {
    lines[NR] = $0
  }
  END {
    for (i = 1; i <= NR; i++) {
      print lines[i]
      if (lines[i] ~ /^include:/ &&
          lines[i] !~ /^include::_attributes/ &&
          i < NR &&
          lines[i+1] !~ /^[[:space:]]*$/) {
        print ""
      }
    }
  }
  ' "$file" > "$tmpfile"

  # Remove the trailing newline if the original file didn't have one
  if ! $ends_with_newline && [ -s "$tmpfile" ]; then
    perl -pi -e 'chomp if eof' "$tmpfile"
  fi

  # Only overwrite if file actually changed
  if ! cmp -s "$file" "$tmpfile"; then
    mv "$tmpfile" "$file"
    printf 'Updated: %s\n' "$file"
  else
    rm "$tmpfile"
  fi
done
