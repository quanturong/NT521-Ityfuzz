#!/bin/bash
# Script để extract và chuẩn bị dataset 57 contracts cho cả Smartian và ItyFuzz
# Đảm bảo có đủ .bin và .abi files cho cả hai fuzzer

set +e

# Màu sắc
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

section() {
    echo -e "${BLUE}==========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}==========================================${NC}"
}

# Đường dẫn
VERISMART_DIR="$HOME/VeriSmart-benchmarks/benchmarks/cve"
OUTPUT_DIR="$HOME/datasets/b1_exact_57"
SMARTIAN_DIR="$OUTPUT_DIR/smartian"
ITYFUZZ_DIR="$OUTPUT_DIR/ityfuzz/contracts"

section "EXTRACT DATASET 57 CONTRACTS CHO CẢ SMARTIAN VÀ ITYFUZZ"

# Kiểm tra VeriSmart-benchmarks
if [ ! -d "$VERISMART_DIR" ]; then
    error "Không tìm thấy VeriSmart-benchmarks: $VERISMART_DIR"
    exit 1
fi

# Tạo thư mục
mkdir -p "$SMARTIAN_DIR"
mkdir -p "$ITYFUZZ_DIR"

# Kiểm tra solc
if ! command -v solc &> /dev/null; then
    warn "solc không được tìm thấy, đang cài đặt..."
    if command -v solc-select &> /dev/null; then
        solc-select install 0.4.26 2>/dev/null || true
        solc-select use 0.4.26
        export PATH="$HOME/.solc-select/current:$PATH"
    else
        error "Cần cài đặt solc-select hoặc solc"
        exit 1
    fi
fi

section "BƯỚC 1: LỌC VÀ COPY CONTRACTS ERC20"

info "Đang quét từ: $VERISMART_DIR"
echo ""

# Danh sách contracts có vấn đề (bỏ qua)
PROBLEMATIC_PATTERNS=(
    "ICO"
    "Presale"
    "PreSale"
    "Crowdsale"
    "CrowdSale"
)

VALID_COUNT=0
SKIPPED_COUNT=0
TARGET_COUNT=57

# Lấy tất cả files từ VeriSmart
ALL_FILES=$(ls -1 "$VERISMART_DIR"/2018-*.sol 2>/dev/null | sort)
TOTAL_FILES=$(echo "$ALL_FILES" | wc -l)

info "Tổng số files: $TOTAL_FILES"
info "Mục tiêu: $TARGET_COUNT contracts ERC20"
info "Đang lọc (bỏ qua ICO/Presale)..."
echo ""

SELECTED_FILES=()

for sol_file in $ALL_FILES; do
    [ ! -f "$sol_file" ] && continue
    
    filename=$(basename "$sol_file")
    contract_name="${filename%.sol}"
    
    # Bỏ qua nếu tên file chứa ICO/Presale
    SKIP=0
    for pattern in "${PROBLEMATIC_PATTERNS[@]}"; do
        if echo "$contract_name" | grep -qi "$pattern"; then
            SKIP=1
            break
        fi
    done
    
    if [ $SKIP -eq 1 ]; then
        SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
        continue
    fi
    
    # Kiểm tra xem có phải ERC20 không (heuristic: có transfer, balanceOf, etc.)
    if grep -qi "function transfer\|function balanceOf\|function totalSupply" "$sol_file" 2>/dev/null; then
        SELECTED_FILES+=("$sol_file")
        VALID_COUNT=$((VALID_COUNT + 1))
        
        if [ $VALID_COUNT -ge $TARGET_COUNT ]; then
            break
        fi
    fi
done

info "✓ Đã chọn $VALID_COUNT contracts"
info "✓ Đã bỏ qua $SKIPPED_COUNT contracts (ICO/Presale)"
echo ""

if [ $VALID_COUNT -lt $TARGET_COUNT ]; then
    warn "Chỉ tìm thấy $VALID_COUNT contracts (mục tiêu: $TARGET_COUNT)"
    warn "Sẽ tiếp tục với $VALID_COUNT contracts"
fi

section "BƯỚC 2: COPY FILES VÀ COMPILE CHO CẢ HAI FUZZER"

# Copy .sol files cho ItyFuzz
info "Copying .sol files cho ItyFuzz..."
for sol_file in "${SELECTED_FILES[@]}"; do
    cp "$sol_file" "$ITYFUZZ_DIR/" 2>/dev/null
done

SOL_COUNT=$(ls -1 "$ITYFUZZ_DIR"/*.sol 2>/dev/null | wc -l)
info "✓ Đã copy $SOL_COUNT file .sol cho ItyFuzz"
echo ""

# Compile cho ItyFuzz
section "COMPILE CHO ITYFUZZ"

cd "$ITYFUZZ_DIR"

# Cài đặt solc version
solc-select install 0.4.26 2>/dev/null || true
solc-select use 0.4.26
export PATH="$HOME/.solc-select/current:$PATH"

info "Compiling với solc..."
solc *.sol -o . --bin --abi --overwrite --combined-json bin-runtime,srcmap-runtime 2>&1 | grep -v "^Error\|^Warning" | head -10 || true

BIN_COUNT=$(ls -1 *.bin 2>/dev/null | wc -l)
ABI_COUNT=$(ls -1 *.abi 2>/dev/null | wc -l)

info "✓ ItyFuzz: $BIN_COUNT file .bin, $ABI_COUNT file .abi"
echo ""

# Compile cho Smartian (từng contract riêng để lấy main contract)
section "COMPILE CHO SMARTIAN"

cd "$ITYFUZZ_DIR"

SMARTIAN_SUCCESS=0
SMARTIAN_FAILED=0

for sol_file in "${SELECTED_FILES[@]}"; do
    [ ! -f "$sol_file" ] && continue
    
    filename=$(basename "$sol_file")
    contract_name="${filename%.sol}"
    
    # Tìm main contract (thường là contract cuối cùng)
    main_contract=$(grep -E "^contract |^library " "$sol_file" 2>/dev/null | tail -1 | sed 's/contract //;s/library //;s/ .*//' | xargs)
    
    if [ -z "$main_contract" ]; then
        main_contract=$(grep -E "^contract " "$sol_file" 2>/dev/null | head -1 | sed 's/contract //;s/ .*//' | xargs)
    fi
    
    # Kiểm tra xem đã có .bin và .abi chưa
    if [ -f "${main_contract}.bin" ] && [ -f "${main_contract}.abi" ]; then
        # Copy với tên contract gốc
        cp "${main_contract}.bin" "$SMARTIAN_DIR/${contract_name}.bin" 2>/dev/null
        cp "${main_contract}.abi" "$SMARTIAN_DIR/${contract_name}.abi" 2>/dev/null
        
        if [ -f "$SMARTIAN_DIR/${contract_name}.bin" ] && [ -f "$SMARTIAN_DIR/${contract_name}.abi" ]; then
            SMARTIAN_SUCCESS=$((SMARTIAN_SUCCESS + 1))
        else
            SMARTIAN_FAILED=$((SMARTIAN_FAILED + 1))
        fi
    else
        # Thử compile riêng
        TEMP_DIR=$(mktemp -d)
        cp "$sol_file" "$TEMP_DIR/"
        
        cd "$TEMP_DIR"
        if solc "$sol_file" -o . --bin --abi --overwrite 2>/dev/null; then
            if [ -f "${main_contract}.bin" ] && [ -f "${main_contract}.abi" ]; then
                cp "${main_contract}.bin" "$SMARTIAN_DIR/${contract_name}.bin" 2>/dev/null
                cp "${main_contract}.abi" "$SMARTIAN_DIR/${contract_name}.abi" 2>/dev/null
                SMARTIAN_SUCCESS=$((SMARTIAN_SUCCESS + 1))
            elif ls *.bin 1> /dev/null 2>&1; then
                # Lấy file .bin và .abi đầu tiên
                first_bin=$(ls -1 *.bin 2>/dev/null | head -1)
                first_abi=$(ls -1 *.abi 2>/dev/null | head -1)
                if [ -n "$first_bin" ] && [ -n "$first_abi" ]; then
                    cp "$first_bin" "$SMARTIAN_DIR/${contract_name}.bin" 2>/dev/null
                    cp "$first_abi" "$SMARTIAN_DIR/${contract_name}.abi" 2>/dev/null
                    SMARTIAN_SUCCESS=$((SMARTIAN_SUCCESS + 1))
                else
                    SMARTIAN_FAILED=$((SMARTIAN_FAILED + 1))
                fi
            else
                SMARTIAN_FAILED=$((SMARTIAN_FAILED + 1))
            fi
        else
            SMARTIAN_FAILED=$((SMARTIAN_FAILED + 1))
        fi
        
        rm -rf "$TEMP_DIR"
        cd "$ITYFUZZ_DIR"
    fi
done

SMARTIAN_BIN_COUNT=$(ls -1 "$SMARTIAN_DIR"/*.bin 2>/dev/null | wc -l)
SMARTIAN_ABI_COUNT=$(ls -1 "$SMARTIAN_DIR"/*.abi 2>/dev/null | wc -l)

info "✓ Smartian: $SMARTIAN_BIN_COUNT file .bin, $SMARTIAN_ABI_COUNT file .abi"
info "  - Thành công: $SMARTIAN_SUCCESS"
info "  - Thất bại: $SMARTIAN_FAILED"
echo ""

cd - > /dev/null

section "BƯỚC 3: KIỂM TRA VÀ TỔNG HỢP"

python3 << 'PYTHON'
import os
from pathlib import Path

ityfuzz_dir = os.path.expanduser("~/datasets/b1_exact_57/ityfuzz/contracts")
smartian_dir = os.path.expanduser("~/datasets/b1_exact_57/smartian")

sol_files = list(Path(ityfuzz_dir).glob("*.sol"))
bin_files_smartian = list(Path(smartian_dir).glob("*.bin"))
abi_files_smartian = list(Path(smartian_dir).glob("*.abi"))
bin_files_ityfuzz = list(Path(ityfuzz_dir).glob("*.bin"))
abi_files_ityfuzz = list(Path(ityfuzz_dir).glob("*.abi"))

print(f"📊 THỐNG KÊ DATASET:")
print(f"  - Số file .sol: {len(sol_files)}")
print(f"  - Số file .bin (ItyFuzz): {len(bin_files_ityfuzz)}")
print(f"  - Số file .abi (ItyFuzz): {len(abi_files_ityfuzz)}")
print(f"  - Số file .bin (Smartian): {len(bin_files_smartian)}")
print(f"  - Số file .abi (Smartian): {len(abi_files_smartian)}")
print()

# Kiểm tra matching
matching_pairs = 0
for bin_file in bin_files_smartian:
    contract_name = bin_file.stem
    abi_file = Path(smartian_dir) / f"{contract_name}.abi"
    if abi_file.exists():
        matching_pairs += 1

print(f"  - Số cặp .bin/.abi khớp (Smartian): {matching_pairs}")
print()

# Kiểm tra xem có đủ 57 không
target = 57
if len(sol_files) >= target - 5 and len(bin_files_ityfuzz) > 0 and len(bin_files_smartian) > 0:
    print("✅ Dataset đã sẵn sàng cho cả Smartian và ItyFuzz!")
    if len(sol_files) >= target:
        print(f"   ✓ Đủ {target} contracts như bài báo!")
    else:
        print(f"   ⚠️  Có {len(sol_files)} contracts (mục tiêu: {target})")
elif len(bin_files_ityfuzz) == 0 or len(bin_files_smartian) == 0:
    print("⚠️  Chưa có đủ file .bin/.abi - cần compile lại")
else:
    print("⚠️  Dataset có thể cần kiểm tra thêm")

PYTHON

section "HOÀN THÀNH"

info "Dataset đã được tạo tại:"
echo "  - ItyFuzz:  $ITYFUZZ_DIR"
echo "  - Smartian: $SMARTIAN_DIR"
echo ""
info "Cấu trúc:"
echo "  ~/datasets/b1_exact_57/"
echo "    ├── ityfuzz/"
echo "    │   └── contracts/"
echo "    │       ├── *.sol"
echo "    │       ├── *.bin"
echo "    │       └── *.abi"
echo "    └── smartian/"
echo "        ├── *.bin"
echo "        └── *.abi"
echo ""
info "Sử dụng:"
echo "  # Cho ItyFuzz:"
echo "  ./fuzz_merged_dataset_figure7.sh $ITYFUZZ_DIR"
echo ""
echo "  # Cho Smartian (tự động dùng dataset ItyFuzz nếu không chỉ định):"
echo "  ./fuzz_merged_dataset_figure7.sh $ITYFUZZ_DIR $SMARTIAN_DIR"

