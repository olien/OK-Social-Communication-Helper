#!/bin/zsh -l
cd "$(dirname "$0")"
./build.sh install 2>&1 | tee build-log.txt
