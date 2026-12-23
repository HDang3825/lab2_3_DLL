# Lab 2 và Lab 3

Thực hành ngày 23/12/2026 trên cụm Docker `lab1`. Hadoop gồm một DataNode và một NodeManager. WordCount dùng JAR có sẵn của Hadoop. Hệ số nhân bản mặc định của cụm là 3. Các lần nạp dữ liệu bài thực hành dùng hệ số 1, riêng bước thử thiếu bản sao đặt tạm 2. Nhật ký Hadoop trong container ghi giờ UTC.

Đọc [Báo cáo thực hành](bao_cao/bao_cao.md) để xem công dụng từng tệp và [Hướng dẫn chạy](bao_cao/huong_dan_chay.md) để kiểm tra hoặc chạy lại.

## Mở nhanh

| Cần xem | Vị trí |
|---|---|
| Lệnh, đầu ra và mã ứng dụng YARN của Lab 2 | [lab2.log](bao_cao/lab2.log), [trạng thái YARN](bao_cao/ket_qua/yarn-jobs.json) |
| WordCount và file mẫu tải về | [Kết quả mẫu](bao_cao/ket_qua/wordcount-sample.tsv), [kết quả lần hai](bao_cao/ket_qua/wordcount-repeat.tsv), [file tải về](bao_cao/ket_qua/sample_downloaded.txt) |
| Lệnh và đầu ra Lab 3 | [lab3.log](bao_cao/lab3.log), [kiểm tra sau khi chạy](bao_cao/ket_qua/kiem-tra-sau-khi-chay.txt) |
| Minh chứng block và bản sao | [128 MiB](bao_cao/ket_qua/fsck-128.txt), [64 MiB](bao_cao/ket_qua/fsck-64.txt), [32 MiB](bao_cao/ket_qua/fsck-32.txt), [replication 2](bao_cao/ket_qua/fsck-rep2.txt), [báo cáo cụm](bao_cao/ket_qua/cluster-report.txt) |
| Minh chứng phục hồi và chênh lệch snapshot | [Trash](bao_cao/ket_qua/trash-move.txt), [snapshotDiff](bao_cao/ket_qua/snapshot-diff.txt), [file gộp](bao_cao/ket_qua/data_merged.txt) |
| Tập lệnh thực hành | [lab2.sh](bao_cao/lab2.sh), [lab3.sh](bao_cao/lab3.sh), [backup.sh](bao_cao/backup.sh) |

## Kiểm tra trên Docker

Mở [NameNode](http://localhost:9870/explorer.html#/user/student) để xem các thư mục HDFS. Mở [ResourceManager](http://localhost:8088/cluster/apps) để tìm hai ứng dụng đã chạy `application_1797994617425_0001` và `application_1797994617425_0002`. Các lệnh sau chỉ đọc, có thể chạy lại trong PowerShell khi cụm đang bật.

```powershell
docker exec namenode hdfs dfs -ls -R /user/student
docker exec namenode hdfs dfs -cat /user/student/output/wordcount/part-r-00000
docker exec namenode hdfs dfs -cat /user/student/output/wordcount_repeat/part-r-00000
docker exec namenode hdfs fsck /user/student/lab3/big.txt -files -blocks -locations
docker exec namenode hdfs fsck /user/student/lab3/nums.txt -files -blocks
docker exec namenode hdfs dfs -count -q -h /user/student/lab3/nhom
docker exec namenode hdfs dfs -ls /user/student/lab3/data/.snapshot
docker exec namenode hdfs snapshotDiff /user/student/lab3/data s2 .
docker exec namenode hdfs dfsadmin -safemode get
```

Hai tập lệnh thực hành tạo dữ liệu tại các tên cố định của đề. Dùng các lệnh kiểm tra phía trên trên cụm hiện tại. Để chạy lại hai tập lệnh từ đầu, dùng một cụm thực hành có các đường dẫn đó còn trống, đặt `dfs.permissions.enabled=true` ở NameNode cho Lab 3 và chép `backup.sh` vào container tại `/tmp/hadoop-lab3-backup.sh`. Bước `-skipTrash` đã xóa `big64.txt`. Xem bản ghi `fsck-64.txt` để kiểm tra các block của file này.

## Lab 2 · Kết quả

Hai job YARN kết thúc thành công, tạo `_SUCCESS` và `part-r-00000` trong hai thư mục `wordcount` và `wordcount_repeat`. Kết quả được đối chiếu bằng `diff`. Lần hai đếm được `data = 3`, `hadoop = 2`, `hdfs = 2`. Lệnh `cmp` xác nhận nội dung file tải về khớp với file mẫu ban đầu. Mapper phát cặp `(từ, 1)` cho từng lần xuất hiện và Reducer cộng các giá trị theo từng từ.

## Lab 3 · Câu hỏi trong đề

1. **Block mặc định 128 MiB.** `big.txt` có 348.888.897 byte, chia thành 3 block. Hai block đầu có 134.217.728 byte mỗi block, block cuối có 80.453.441 byte.
2. **Block 64 MiB.** `big64.txt` có 6 block. Năm block đầu có 67.108.864 byte mỗi block, block cuối có 13.344.577 byte.
3. **Hai cột của `-du`.** Cột một là kích thước dữ liệu. Cột hai là dung lượng HDFS tính theo hệ số nhân bản. Với replication 1 thì hai số bằng nhau. Khi đặt replication 2 cho `big64.txt`, `du` ghi 332,7 MiB và 665,5 MiB ngay cả khi `fsck` báo 6 block còn thiếu bản sao trên cụm một DataNode.
4. **Quyền 750 và 700.** Cả hai cho owner toàn quyền. Với 750, group được đọc và đi qua thư mục. Với 700, group không có quyền. Lệnh đổi nhóm là `hdfs dfs -chgrp ketoan /user/student/lab3/private`. Phần kiểm tra dùng tài khoản `nobody` và `daemon` có sẵn trong container. Lab 1 vốn dùng `dfs.permissions.enabled=false`. NameNode được bật tạm kiểm tra quyền cho phần thực hành và trả về cấu hình gốc sau đó. Thông báo từ chối nằm trong nhật ký Lab 3.
5. **Quota số tên.** `f3.txt` bị từ chối vì chính thư mục chiếm một tên, cộng `f1.txt` và `f2.txt` là đủ 3. Với quota dung lượng 200 MiB, file nhỏ ghi được còn `big.txt` vượt hạn mức.
6. **Snapshot và Trash.** Snapshot giữ trạng thái thư mục tại thời điểm chụp, nên có thể lấy lại file bị xóa hoặc phiên bản cũ. Trash giữ file đi qua lệnh xóa trong thời gian cấu hình. Bài thực hành bật 60 phút ở lệnh xóa cụ thể bằng `-D fs.trash.interval=60`, với cấu hình mặc định của cụm vẫn là 0.
7. **Append.** HDFS hỗ trợ thêm dữ liệu vào cuối block cuối hoặc ghi block mới. Sửa giữa file nằm ngoài mô hình ghi và API của HDFS. `getmerge` lấy nội dung các file trong thư mục HDFS về một file cục bộ.

## Lab 3 · Bài tổng hợp

1. `nums.txt` có 168.888.897 byte. Với block 32 MiB (33.554.432 byte), dự đoán 6 block bằng phép chia làm tròn lên. Phần dư là 1.116.737 byte.
2. Quota của `nhom` bằng 6, gồm chính thư mục và 5 file. Lần nạp file thứ sáu bị từ chối.
3. `log.txt` có quyền `640`. Chủ sở hữu có quyền đọc và ghi, tài khoản trong nhóm đọc được, tài khoản ngoài nhóm bị từ chối.
4. Từ snapshot `s2`, kết quả `snapshotDiff` có `M` cho thư mục thay đổi, `+` cho `f3.txt` mới và `-` cho `f2.txt` đã xóa. `f2.txt` vẫn đọc được trong `.snapshot/s2`.
5. `backup.sh` đặt tên snapshot theo ngày giờ Việt Nam đến giây và nhận đường dẫn thư mục snapshot làm đối số tùy chọn. Thư mục mặc định là `/user/student/lab3/data`. Lần chạy thực tế tạo `backup_20261223_100613`.
