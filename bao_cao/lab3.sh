#!/usr/bin/env bash
set -euo pipefail

work=/tmp/hadoop-lab23/lab3
base=/user/student/lab3
mkdir -p "$work"
cd "$work"

expect_failure() {
  local expected=$1 output
  shift
  if output=$("$@" 2>&1); then
    printf '%s\nLENH THANH CONG NGOAI DU KIEN: %s\n' "$output" "$*" >&2
    return 1
  fi
  printf '%s\n' "$output"
  grep -Eiq -- "$expected" <<< "$output"
}

leave_safe_mode() {
  hdfs dfsadmin -safemode leave
}

set -x
hdfs dfs -test -e /user/student/input/sample.txt
hdfs dfs -mkdir -p "$base"
hdfs dfsadmin -report > cluster-report.txt
head -n 20 cluster-report.txt
grep 'Live datanodes (1)' cluster-report.txt

printf '\nBLOCK VA BAN SAO\n'
seq 1 40000000 > big.txt
wc -c < big.txt
hdfs dfs -D dfs.replication=1 -D dfs.blocksize=134217728 -put big.txt "$base/big.txt"
hdfs dfs -ls -h "$base"
hdfs fsck "$base/big.txt" -files -blocks -locations | tee fsck-128.txt
grep -E 'Total blocks \(validated\):[[:space:]]+3([^0-9]|$)' fsck-128.txt
grep 'len=80453441' fsck-128.txt
hdfs dfs -D dfs.replication=1 -D dfs.blocksize=67108864 -put big.txt "$base/big64.txt"
hdfs fsck "$base/big64.txt" -files -blocks | tee fsck-64.txt
grep -E 'Total blocks \(validated\):[[:space:]]+6([^0-9]|$)' fsck-64.txt
grep 'len=13344577' fsck-64.txt
hdfs dfs -stat '%n | size=%b | block=%o | rep=%r' "$base/big*.txt"
hdfs dfs -setrep 2 "$base/big64.txt"
hdfs fsck "$base/big64.txt" | tee fsck-rep2.txt
grep -Ei 'Under-replicated blocks:[[:space:]]+6([^0-9]|$)' fsck-rep2.txt
hdfs dfs -du -h "$base/big64.txt"
hdfs dfs -setrep 1 "$base/big64.txt"
hdfs dfs -df -h /
hdfs dfs -du -h "$base"

printf '\nQUYEN TRUY CAP\n'
printf 'Bang luong phong ke toan - du lieu mau\n' > luong.txt
hdfs dfs -mkdir "$base/private"
hdfs dfs -D dfs.replication=1 -put luong.txt "$base/private/"
hdfs dfs -chmod 700 "$base/private"
hdfs dfs -ls -d "$base/private"
runuser -u nobody -- id
expect_failure 'Permission denied' runuser -u nobody -- hdfs dfs -cat "$base/private/luong.txt"
hdfs dfs -cat "$base/private/luong.txt"
hdfs dfs -chgrp ketoan "$base/private"
hdfs dfs -ls -d "$base/private"

printf '\nHAN MUC\n'
for i in 1 2 3 4 5 6; do printf 'file %s\n' "$i" > "f$i.txt"; done
hdfs dfs -mkdir "$base/quota" "$base/space"
hdfs dfsadmin -setQuota 3 "$base/quota"
hdfs dfs -D dfs.replication=1 -put f1.txt f2.txt "$base/quota/"
expect_failure 'quota.*exceed|NSQuotaExceededException' hdfs dfs -D dfs.replication=1 -put f3.txt "$base/quota/"
hdfs dfs -count -q -h "$base/quota"
hdfs dfsadmin -setSpaceQuota 200m "$base/space"
hdfs dfs -D dfs.replication=1 -put f1.txt "$base/space/"
expect_failure 'DiskSpace quota.*exceed|DSQuotaExceededException' hdfs dfs -D dfs.replication=1 -put big.txt "$base/space/"
hdfs dfs -count -q -h "$base/space"
hdfs dfs -ls "$base/space"
hdfs dfsadmin -clrQuota "$base/quota"
hdfs dfsadmin -clrSpaceQuota "$base/space"

printf '\nSNAPSHOT VA TRASH\n'
hdfs dfs -mkdir "$base/data"
hdfs dfs -D dfs.replication=1 -put f1.txt f2.txt "$base/data/"
hdfs dfsadmin -allowSnapshot "$base/data"
hdfs dfs -createSnapshot "$base/data" s1
hdfs dfs -rm "$base/data/f1.txt"
hdfs dfs -ls "$base/data/.snapshot/s1"
hdfs dfs -D dfs.replication=1 -cp "$base/data/.snapshot/s1/f1.txt" "$base/data/"
hdfs dfs -cat "$base/data/f1.txt"
hdfs snapshotDiff "$base/data" s1 .
hdfs lsSnapshottableDir

hdfs getconf -confKey fs.trash.interval
hdfs dfs -D fs.trash.interval=60 -rm "$base/data/f2.txt" 2>&1 | tee trash-move.txt
grep -F 'to trash at:' trash-move.txt
trash_path=$(sed -n 's/.* to trash at: \([^ ]*\).*/\1/p' trash-move.txt | tail -n 1)
[[ -n "$trash_path" ]]
if [[ "$trash_path" == *"$base/data/f2.txt" ]]; then
  trash_file=$trash_path
else
  trash_file="${trash_path%/}$base/data/f2.txt"
fi
hdfs dfs -ls "$trash_file"
hdfs dfs -mv "$trash_file" "$base/data/"
hdfs dfs -cat "$base/data/f2.txt"
hdfs dfs -D fs.trash.interval=60 -rm -skipTrash "$base/big64.txt"
if hdfs dfs -test -e "$base/big64.txt"; then exit 1; fi

printf '\nLENH TIEN ICH VA SAFE MODE\n'
printf 'dong 1\n' > a.txt
printf 'dong 2\n' > b.txt
hdfs dfs -D dfs.replication=1 -put a.txt "$base/log.txt"
hdfs dfs -appendToFile b.txt "$base/log.txt"
hdfs dfs -cat "$base/log.txt"
hdfs dfs -tail "$base/big.txt"
hdfs dfs -getmerge "$base/data" data_merged.txt
cat data_merged.txt
hdfs dfs -test -e "$base/log.txt" && printf 'Ton tai\n'

hdfs dfsadmin -safemode get | grep -F 'Safe mode is OFF'
trap leave_safe_mode EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
hdfs dfsadmin -safemode enter
expect_failure 'safe mode' hdfs dfs -D dfs.replication=1 -put f3.txt "$base/"
leave_safe_mode
trap - EXIT INT TERM
hdfs dfsadmin -safemode get | grep -F 'Safe mode is OFF'

printf '\nBAI TAP TONG HOP\n'
seq 1 20000000 > nums.txt
wc -c < nums.txt
hdfs dfs -D dfs.replication=1 -D dfs.blocksize=33554432 -put nums.txt "$base/nums.txt"
hdfs fsck "$base/nums.txt" -files -blocks | tee fsck-32.txt
grep -E 'Total blocks \(validated\):[[:space:]]+6([^0-9]|$)' fsck-32.txt
grep 'len=1116737' fsck-32.txt

hdfs dfs -mkdir "$base/nhom"
hdfs dfsadmin -setQuota 6 "$base/nhom"
hdfs dfs -D dfs.replication=1 -put f1.txt f2.txt f3.txt f4.txt f5.txt "$base/nhom/"
expect_failure 'quota.*exceed|NSQuotaExceededException' hdfs dfs -D dfs.replication=1 -put f6.txt "$base/nhom/"
hdfs dfs -count -q -h "$base/nhom"
hdfs dfs -ls "$base/nhom"

reader_group=$(id -gn nobody)
hdfs dfs -chgrp "$reader_group" "$base/log.txt"
hdfs dfs -chmod 640 "$base/log.txt"
hdfs dfs -ls "$base/log.txt"
hdfs dfs -cat "$base/log.txt"
runuser -u nobody -- id
runuser -u nobody -- hdfs dfs -cat "$base/log.txt"
runuser -u daemon -- id
expect_failure 'Permission denied' runuser -u daemon -- hdfs dfs -cat "$base/log.txt"

hdfs dfs -createSnapshot "$base/data" s2
hdfs dfs -D dfs.replication=1 -put f3.txt "$base/data/"
hdfs dfs -rm "$base/data/f2.txt"
hdfs snapshotDiff "$base/data" s2 . | tee snapshot-diff.txt
grep -Eq '^M[[:space:]]' snapshot-diff.txt
grep -Eq '^\+[[:space:]].*f3\.txt' snapshot-diff.txt
grep -Eq '^-[[:space:]].*f2\.txt' snapshot-diff.txt
bash /tmp/hadoop-lab3-backup.sh "$base/data"
hdfs dfs -ls "$base/data/.snapshot"
hdfs dfs -ls "$base"
printf '\nLAB 3 HOAN TAT\n'
