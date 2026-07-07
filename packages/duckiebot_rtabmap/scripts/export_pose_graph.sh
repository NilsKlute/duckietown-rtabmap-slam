#!/bin/bash
# Exports an rtabmap .db to a plain-text g2o pose graph (nodes + odometry/loop-closure
# edges) for offline analysis, instead of dealing with the raw SQLite database.
# Usage: export_pose_graph.sh [path-to-rtabmap.db]
set -e

DB_PATH="${1:-/home/duckie/output/pose_graph/rtabmap.db}"

rtabmap-export --poses --poses_format 4 \
  --output pose_graph \
  --output_dir "$(dirname "$DB_PATH")" \
  "$DB_PATH"
