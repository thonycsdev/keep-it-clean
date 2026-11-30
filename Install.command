#!/bin/bash
# Double-click this file to install the Self-Cleaning Folder.
cd "$(dirname "$0")" || exit 1
bash ./keep-it-clean.sh install
echo
read -n 1 -s -r -p "You can close this window now (or press any key)."
echo
