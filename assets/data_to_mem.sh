#!/bin/bash

print_usage() {
  echo "$0 <filename_src> <filename_dst> <byte_grouping>"
  echo "   ex: $0 mario.data mario.mem 4"
  echo "      mario.mem will have 4 byte hex entries every line"
  exit 1
}

if [[ -z "$3" ]]
then
  print_usage
fi

src="$1"
dst="$2"
grp="$3"

xxd -p -c "$grp" "$src" > "$dst"


