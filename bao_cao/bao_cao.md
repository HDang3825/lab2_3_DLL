# Báo cáo thực hành Lab 2 và Lab 3

Thực hành ngày 23/12/2026 trên cụm Hadoop Docker của Lab 1. Lab 2 thực hành thao tác HDFS và chạy WordCount trên YARN. Lab 3 thực hành chia block, nhân bản, phân quyền, quota, phục hồi file và safe mode. Các lệnh kiểm tra trực tiếp và quy trình chạy lại nằm trong [Hướng dẫn chạy](huong_dan_chay.md).

## 1. Tệp trong thư mục báo cáo

| Tệp | Nội dung và công dụng |
|---|---|
| [README.md](../README.md) | Mục lục bàn giao, liên kết nhanh đến minh chứng và phần trả lời các câu hỏi của đề. |
| [bao_cao.md](bao_cao.md) | Báo cáo kết quả và giải thích từng tệp trong bộ bàn giao. |
| [huong_dan_chay.md](huong_dan_chay.md) | Chỉ cách xem minh chứng, kiểm tra cụm hiện tại và chạy lại hai bài trên cụm thực hành. |
| [lab2.sh](lab2.sh) | Tạo dữ liệu mẫu, tải lên HDFS, thực hành sao chép, tải xuống và xóa tệp mẫu phụ. Chạy hai job WordCount rồi so sánh đầu ra với số đếm dự kiến. |
| [lab2.log](lab2.log) | Nhật ký Lab 2. Tìm `completed successfully` để xem hai job hoàn tất và `LAB 2 HOAN TAT` để xác nhận bước đối chiếu cuối đã chạy xong. |
| [lab3.sh](lab3.sh) | Tạo dữ liệu để đo block và bản sao, kiểm tra quyền và quota, phục hồi dữ liệu, thực hành safe mode và chạy bài tổng hợp. Tập lệnh gọi `backup.sh` ở cuối. |
| [lab3.log](lab3.log) | Nhật ký Lab 3, gồm lệnh, đầu ra, các lần điều chỉnh khi thực hành và các lỗi dự kiến. Tìm `Permission denied`, `quota`, `Created snapshot` và `LAB 3 HOAN TAT` để đến các bước tương ứng. |
| [backup.sh](backup.sh) | Tạo snapshot có tên `backup_YYYYMMDD_HHMMSS` theo giờ Việt Nam. Mặc định dùng thư mục `/user/student/lab3/data`, có thể truyền thư mục HDFS khác đã cho phép snapshot. |

## 2. Kết quả Lab 2 · Thao tác HDFS và WordCount

Tệp mẫu đã được tải lên HDFS, đọc lại, sao chép và tải về. Lệnh `cmp` xác nhận bản tải về trùng với tệp ban đầu. Hai job WordCount đều trả về `SUCCEEDED`. Với WordCount, Mapper phát một cặp `(từ, 1)` cho mỗi lần gặp từ, còn Reducer cộng các giá trị theo từng từ.

| Tệp trong `ket_qua/` | Nội dung và cách dùng |
|---|---|
| [sample.txt](ket_qua/sample.txt) | Văn bản mẫu đầu vào của job thứ nhất, lưu trên HDFS tại `/user/student/input/sample.txt`. Nội dung tiếng Anh là dữ liệu thử để đếm từ. |
| [sample_downloaded.txt](ket_qua/sample_downloaded.txt) | Bản tải từ HDFS về bằng `hdfs dfs -get`. So sánh với `sample.txt` để xác nhận thao tác tải xuống giữ nguyên nội dung. |
| [sample_repeat.txt](ket_qua/sample_repeat.txt) | Đầu vào của job thứ hai, gồm hai dòng có các từ lặp. Có thể đếm bằng tay để kiểm tra kết quả. |
| [wordcount-sample.tsv](ket_qua/wordcount-sample.tsv) | Kết quả của job thứ nhất. Mỗi dòng gồm một từ và số lần xuất hiện, phân cách bằng tab. Ví dụ `and` có 4 lần, `word` có 3 lần, `hadoop` có 2 lần. |
| [wordcount-repeat.tsv](ket_qua/wordcount-repeat.tsv) | Kết quả của job thứ hai. `data` có 3 lần, `hadoop` và `hdfs` mỗi từ có 2 lần. |
| [yarn-jobs.json](ket_qua/yarn-jobs.json) | Dữ liệu lấy từ ResourceManager gồm mã ứng dụng, thời gian chạy và trạng thái. Cả hai ứng dụng có `state` là `FINISHED` và `finalStatus` là `SUCCEEDED`. |

Hai thư mục đầu ra trên HDFS là `/user/student/output/wordcount` và `/user/student/output/wordcount_repeat`. Mỗi thư mục có `_SUCCESS` đánh dấu job đã hoàn tất và `part-r-00000` chứa bảng đếm.

## 3. Kết quả Lab 3 · Quản trị HDFS

### Block và bản sao

| Tệp trong `ket_qua/` | Nội dung và cách dùng |
|---|---|
| [cluster-report.txt](ket_qua/cluster-report.txt) | Đầu ra của `hdfs dfsadmin -report` với dung lượng, tình trạng block và số DataNode. Dòng `Live datanodes (1)` giải thích vì sao cụm chỉ giữ được một bản sao của mỗi block. Đây là báo cáo toàn cụm tại thời điểm lấy số liệu. |
| [fsck-128.txt](ket_qua/fsck-128.txt) | Báo cáo của `big.txt` (348.888.897 byte) với block 128 MiB. Có 3 block, gồm hai block 134.217.728 byte và block cuối 80.453.441 byte. Có địa chỉ DataNode giữ từng block. |
| [fsck-64.txt](ket_qua/fsck-64.txt) | Báo cáo của `big64.txt`, cùng nội dung với `big.txt` nhưng ghi theo block 64 MiB. Có 6 block, block cuối 13.344.577 byte. Dùng tệp này để kiểm tra sau khi bước `-skipTrash` đã xóa `big64.txt`. |
| [fsck-32.txt](ket_qua/fsck-32.txt) | Báo cáo của `nums.txt` (168.888.897 byte) với block 32 MiB. Có 6 block, block cuối 1.116.737 byte, khớp với phép tính trước khi tải lên. |
| [fsck-rep2.txt](ket_qua/fsck-rep2.txt) | Báo cáo khi đặt replication bằng 2 cho `big64.txt`. Dòng `Under-replicated blocks: 6` cho thấy cả sáu block đều thiếu một bản sao trên cụm một DataNode. |

Trong đầu ra `fsck`, `len=` là kích thước thực của block và `Live_repl=` là số bản sao hiện có. Trong đầu ra `du`, cột đầu là kích thước dữ liệu, cột thứ hai là dung lượng HDFS tính theo replication. Với `big64.txt`, hai cột lần lượt là 332,7 MiB và 665,5 MiB khi đặt replication 2. Sau thử nghiệm, replication được đưa về 1.

### Quyền, hạn mức và safe mode

- **Quyền thư mục `private`.** Quyền `700` cho chủ sở hữu đọc, ghi và truy cập thư mục. Tài khoản `nobody` bị từ chối. Với `750`, nhóm có thêm quyền đọc và truy cập thư mục. Nhóm của `private` được đổi thành `ketoan`.
- **Quyền tệp `log.txt`.** Quyền `640` cho chủ sở hữu đọc và ghi, cho nhóm đọc. Tài khoản `nobody` trong nhóm `nogroup` đọc được. Tài khoản `daemon` ngoài nhóm bị từ chối. Phần thực hành dùng tài khoản trong container và bật tạm kiểm tra quyền trên NameNode.
- **Quota số tên.** Quota 3 gồm chính thư mục và hai tệp, nên tệp thứ ba bị từ chối. Trong bài tổng hợp, thư mục `nhom` có quota 6, chứa được năm tệp và từ chối tệp thứ sáu.
- **Quota dung lượng.** Với hạn mức 200 MiB, tệp nhỏ ghi được còn `big.txt` bị từ chối. HDFS tính dung lượng theo replication và kiểm tra phần chỗ cần cấp cho block khi ghi.
- **Safe mode.** Thao tác ghi bị từ chối khi safe mode bật. Nhật ký ghi lại lần kiểm tra sau khi thoát chế độ này với trạng thái `Safe mode is OFF`.

Các lượt bị từ chối ở trên là kết quả dự kiến của phép thử. Xem thông báo cụ thể trong [lab3.log](lab3.log).

### Snapshot, Trash và thao tác tệp

| Tệp trong `ket_qua/` | Nội dung và cách dùng |
|---|---|
| [trash-move.txt](ket_qua/trash-move.txt) | Đầu ra khi xóa `f2.txt` với Trash bật 60 phút ở lệnh thử. Dòng `to trash at:` ghi đường dẫn tệp trong Trash. Nhật ký Lab 3 ghi tiếp bước chuyển tệp về thư mục ban đầu. |
| [snapshot-diff.txt](ket_qua/snapshot-diff.txt) | So sánh snapshot `s2` với hiện tại. `M .` cho biết thư mục có thay đổi, `+ ./f3.txt` là tệp được thêm và `- ./f2.txt` là tệp đã xóa. |
| [data_merged.txt](ket_qua/data_merged.txt) | Kết quả `getmerge` tại thời điểm thư mục còn `f1.txt` và `f2.txt`. Tệp cục bộ có hai dòng `file 1` và `file 2`. |
| [kiem-tra-sau-khi-chay.txt](ket_qua/kiem-tra-sau-khi-chay.txt) | Đầu ra kiểm tra sau khi khôi phục cấu hình NameNode. Có trạng thái safe mode, snapshot, quyền tệp, quota thư mục `nhom` và hai thư mục kết quả WordCount. |

Trong snapshot `s1`, bản `f1.txt` còn truy cập được sau khi xóa tệp hiện tại và đã được sao chép về. Snapshot `s2` được dùng để quan sát thay đổi. Tập lệnh sao lưu đã tạo thêm `backup_20261223_100613`. Snapshot giữ trạng thái của thư mục tại một thời điểm, còn Trash giữ tệp được chuyển vào thùng rác khi xóa. Sau phép thử, cấu hình kiểm tra quyền của NameNode đã được trả về thiết lập ban đầu.

Đầu ra Hadoop trong các tệp minh chứng được giữ nguyên để tiện đối chiếu với lệnh. Các kết quả, ký hiệu và thao tác tương ứng được giải thích bằng tiếng Việt trong báo cáo này.
