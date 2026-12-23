# Hướng dẫn kiểm tra và chạy lại Lab 2, Lab 3

Nếu chỉ cần xem kết quả đã lưu, mở [Báo cáo thực hành](bao_cao.md) và các tệp minh chứng trong `ket_qua/`. Phần 1 dùng để kiểm tra cụm Docker hiện có. Phần 2 dùng khi muốn thực hành lại từ đầu.

## 1. Kiểm tra kết quả trên cụm hiện có

### Kiểm tra cụm Hadoop

Bật Docker Desktop. Nếu cụm đang dừng, mở PowerShell tại thư mục chứa tệp Compose của Lab 1 rồi chạy:

```powershell
docker compose up -d
docker compose ps
```

Ví dụ dưới đây dùng container tên `namenode`. Nếu tên khác, xem cột `NAMES` từ `docker ps` rồi thay tên container trong lệnh.

```powershell
docker exec namenode hdfs dfsadmin -safemode get
docker exec namenode hdfs dfsadmin -report
docker exec namenode yarn node -list
```

Trước khi thực hành, HDFS cần báo `Safe mode is OFF`, có một DataNode hoạt động và YARN có NodeManager ở trạng thái `RUNNING`. Nếu Compose mở cổng 9870 và 8088, có thể xem trực tiếp trên trình duyệt. [NameNode](http://localhost:9870/explorer.html#/user/student) · [ResourceManager](http://localhost:8088/cluster/apps)

### Kiểm tra Lab 2

```powershell
docker exec namenode hdfs dfs -ls /user/student/input
docker exec namenode hdfs dfs -ls /user/student/output/wordcount /user/student/output/wordcount_repeat
docker exec namenode hdfs dfs -cat /user/student/output/wordcount/part-r-00000
docker exec namenode hdfs dfs -cat /user/student/output/wordcount_repeat/part-r-00000
```

Mỗi thư mục đầu ra có `_SUCCESS` và `part-r-00000`. Lần chạy thứ hai cho kết quả `data = 3`, `hadoop = 2` và `hdfs = 2`. Hai mã ứng dụng và kết quả lần chạy đã bàn giao nằm trong [yarn-jobs.json](ket_qua/yarn-jobs.json).

### Kiểm tra Lab 3

```powershell
docker exec namenode hdfs fsck /user/student/lab3/big.txt -files -blocks -locations
docker exec namenode hdfs fsck /user/student/lab3/nums.txt -files -blocks
docker exec namenode hdfs dfs -ls -d /user/student/lab3/private /user/student/lab3/log.txt
docker exec namenode hdfs dfs -count -q -h /user/student/lab3/nhom
docker exec namenode hdfs dfs -ls /user/student/lab3/data/.snapshot
docker exec namenode hdfs snapshotDiff /user/student/lab3/data s2 .
docker exec namenode hdfs dfs -cat /user/student/lab3/data/.snapshot/s2/f2.txt
```

- `big.txt` có 3 block và `nums.txt` có 6 block. Kết quả của `big64.txt` nằm trong [fsck-64.txt](ket_qua/fsck-64.txt) vì tệp đã được xóa ở bước thử `-skipTrash`.
- `private` hiển thị `drwx------` và `log.txt` hiển thị `-rw-r-----`. Log ghi kết quả thử truy cập lúc NameNode bật kiểm tra quyền. [lab3.log](lab3.log)
- `nhom` có quota 6, gồm chính thư mục và 5 tệp. Danh sách snapshot có `s1`, `s2` và một snapshot `backup_...`. Chênh lệch của `s2` gồm thư mục thay đổi, `f3.txt` được thêm và `f2.txt` bị xóa. Tệp `f2.txt` vẫn đọc được từ `s2`.

## 2. Chạy lại từ đầu

### Chuẩn bị môi trường

1. Dùng cụm Docker của Lab 1 hoặc cụm thực hành tương đương có HDFS, YARN và các công cụ Hadoop trong container. Lab 3 cần một DataNode, quyền quản trị HDFS, quyền chạy `runuser` trong container và các tài khoản hệ điều hành `nobody`, `daemon`. Dành ít nhất 1 GiB dung lượng trống cho dữ liệu thực hành.
2. Dùng cụm thực hành có các đường dẫn `/user/student/input`, `/user/student/output` và `/user/student/lab3` còn trống. Các tập lệnh dùng tên cố định nên có thể dừng nếu file hoặc thư mục đầu ra đã tồn tại. Khởi động lại container vẫn giữ dữ liệu trên volume HDFS. Nếu đang dùng cụm chứa kết quả bàn giao, xem trực tiếp bằng các lệnh ở phần 1.
3. Bật `dfs.permissions.enabled=true` cho NameNode trước khi chạy Lab 3. Với cấu hình Docker của Lab 1, sửa giá trị `HDFS_CONF_dfs_permissions_enabled=true` tại nơi Compose khai báo môi trường cho NameNode, rồi chạy lại `docker compose up -d` trong thư mục Lab 1 để áp dụng. Nếu dùng cách cấu hình khác, đặt thuộc tính `dfs.permissions.enabled` thành `true` trong `hdfs-site.xml` mà NameNode thực sự nạp. Kiểm tra lại sau khi NameNode khởi động:

```powershell
docker exec namenode hdfs getconf -confKey dfs.permissions.enabled
docker exec namenode hdfs dfsadmin -safemode get
```

Kết quả cần là `true` và `Safe mode is OFF`.

### Chép tập lệnh và chạy Lab 2

Mở PowerShell trong thư mục `bao_cao` chứa ba tệp `.sh`. Chép cả ba vào container:

```powershell
docker cp .\lab2.sh namenode:/tmp/hadoop-lab2.sh
docker cp .\lab3.sh namenode:/tmp/hadoop-lab3.sh
docker cp .\backup.sh namenode:/tmp/hadoop-lab3-backup.sh
```

Chạy Lab 2 và lưu đầu ra của lượt chạy mới:

```powershell
docker exec namenode bash /tmp/hadoop-lab2.sh 2>&1 |
    ForEach-Object { "$_" } |
    Tee-Object -FilePath .\lab2-chay-lai.log
```

Xác nhận dòng cuối có `LAB 2 HOAN TAT`. Lab 3 cần tệp `/user/student/input/sample.txt` do Lab 2 tạo.

### Chạy Lab 3

```powershell
docker exec namenode bash /tmp/hadoop-lab3.sh 2>&1 |
    ForEach-Object { "$_" } |
    Tee-Object -FilePath .\lab3-chay-lai.log
```

Các thông báo từ chối quyền, vượt quota và từ chối ghi trong safe mode là đầu ra dự kiến ở những bước thử tương ứng. Lượt chạy hoàn tất khi có dòng `LAB 3 HOAN TAT`. Kiểm tra lại `Safe mode is OFF` và danh sách snapshot bằng các lệnh ở phần 1.

`lab3.sh` tự gọi `backup.sh` tại `/tmp/hadoop-lab3-backup.sh`. Để tạo thêm một snapshot sau khi Lab 3 hoàn tất, chạy:

```powershell
docker exec namenode bash /tmp/hadoop-lab3-backup.sh /user/student/lab3/data
```

Các tập lệnh lưu đầu ra chi tiết bên trong container ở `/tmp/hadoop-lab23/lab2` và `/tmp/hadoop-lab23/lab3`. Có thể dùng `docker cp` để lấy riêng tệp cần đối chiếu:

```powershell
docker cp namenode:/tmp/hadoop-lab23/lab3/fsck-32.txt .\fsck-32-chay-lai.txt
```
