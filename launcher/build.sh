#!/bin/sh
set -eu
cd "$(dirname "$0")"
export CGO_ENABLED=0
GOOS=linux GOARCH=amd64 go build -trimpath -ldflags="-s -w" -o RidgelineLauncher .
GOOS=windows GOARCH=amd64 go build -trimpath -ldflags="-s -w" -o RidgelineLauncher.exe .
zip -q RidgelineLauncher-Linux.zip RidgelineLauncher install.sh README.txt
zip -q RidgelineLauncher-Windows.zip RidgelineLauncher.exe README.txt
