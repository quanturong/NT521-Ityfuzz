Repo này phục vụ việc chạy ItyFuzz để fuzz smart contracts và tổng hợp kết quả cho môn NT521.

Vì nhóm cài ItyFuzz bằng ityfuzzup (binary pre-built) nên repo không chứa source code của ItyFuzz. Repo chỉ gồm:

Scripts: chạy fuzzing + gom dữ liệu/kết quả

Datasets: các smart contracts (đa số đã compile sẵn: .bin, .abi, kèm .sol nếu cần)