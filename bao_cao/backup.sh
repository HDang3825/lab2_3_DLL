#!/usr/bin/env bash
set -euo pipefail

data_dir=${1:-/user/student/lab3/data}
snapshot_name="backup_$(TZ=Asia/Ho_Chi_Minh date +%Y%m%d_%H%M%S)"
hdfs dfs -createSnapshot "$data_dir" "$snapshot_name"
