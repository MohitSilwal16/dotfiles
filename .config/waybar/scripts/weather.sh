#!/usr/bin/env bash

temp=$(curl -s "wttr.in/?format=%t" 2>/dev/null)
if [[ -n "$temp" ]]; then
  echo " $temp"
else
  echo ""
fi
