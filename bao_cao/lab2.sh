#!/usr/bin/env bash
set -euo pipefail

work=/tmp/hadoop-lab23/lab2
input=/user/student/input
output=/user/student/output
mkdir -p "$work"
cd "$work"

set -x
hadoop version
hdfs dfsadmin -report
yarn node -list
hdfs getconf -confKey fs.defaultFS
hdfs getconf -confKey dfs.replication

cat > sample.txt <<'DATA'
hadoop stores data across machines and hadoop processes data close to its blocks
hdfs splits a file into blocks and hdfs tracks where each block is stored
mapreduce maps each word to a count and reduces counts for the same word
wordcount is a small mapreduce job and wordcount shows how often each word appears
DATA
hdfs dfs -mkdir -p "$input" "$output"
hdfs dfs -D dfs.replication=1 -put sample.txt "$input/"
hdfs dfs -ls "$input"
hdfs dfs -cat "$input/sample.txt"
hdfs dfs -cp "$input/sample.txt" "$input/sample_copy.txt"
hdfs dfs -ls "$input"
hdfs dfs -rm "$input/sample_copy.txt"
hdfs dfs -get "$input/sample.txt" sample_downloaded.txt
cmp sample.txt sample_downloaded.txt

printf 'distributed storage practice\n' > practice.txt
hdfs dfs -D dfs.replication=1 -put practice.txt "$input/"
hdfs dfs -cat "$input/practice.txt"
hdfs dfs -rm "$input/practice.txt"
hdfs dfs -ls "$input"

shopt -s nullglob
examples=("$HADOOP_HOME"/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar)
[[ ${#examples[@]} -eq 1 ]]
hadoop jar "${examples[0]}" wordcount -D dfs.replication=1 "$input/sample.txt" "$output/wordcount"
hdfs dfs -ls "$output/wordcount"
hdfs dfs -test -e "$output/wordcount/_SUCCESS"
hdfs dfs -cat "$output/wordcount/part-r-00000" | tee wordcount-sample.tsv
awk '{for (i=1; i<=NF; i++) count[$i]++} END {for (word in count) print word "\t" count[word]}' sample.txt | LC_ALL=C sort > expected-sample.tsv
diff -u expected-sample.tsv wordcount-sample.tsv

printf 'hadoop hadoop hdfs\nhdfs data data data\n' > sample_repeat.txt
hdfs dfs -D dfs.replication=1 -put sample_repeat.txt "$input/"
hadoop jar "${examples[0]}" wordcount -D dfs.replication=1 "$input/sample_repeat.txt" "$output/wordcount_repeat"
hdfs dfs -ls "$output/wordcount_repeat"
hdfs dfs -test -e "$output/wordcount_repeat/_SUCCESS"
hdfs dfs -cat "$output/wordcount_repeat/part-r-00000" | tee wordcount-repeat.tsv
printf 'data\t3\nhadoop\t2\nhdfs\t2\n' > expected-repeat.tsv
diff -u expected-repeat.tsv wordcount-repeat.tsv
printf '\nLAB 2 HOAN TAT\n'
