#!/usr/bin/env bash
if command -v nvidia-smi &>/dev/null; then
  usage=$(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null)
  if [[ "$usage" =~ ^[0-9]+$ ]]; then
    echo "$usage"
    exit 0
  fi
fi
echo "N/A"
