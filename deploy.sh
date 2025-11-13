#!/bin/bash
set -e

echo "Mulai proses deploy..."

TARGET_DIR="/var/www/html"

mkdir -p $TARGET_DIR

cp -r index.php $TARGET_DIR/

echo "Deploy selesai ✅"
