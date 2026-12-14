#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/storage"
printf '%s\n' 'dokumen-sintetis' > "$WORK/storage/dokumen.txt"
printf '%s\n' 'kunci-sintetis' > "$WORK/key"
KEY_FILE="$WORK/key"
if command -v cygpath >/dev/null 2>&1; then
    KEY_FILE=$(cygpath -w "$KEY_FILE")
fi
printf '%s\n' 'backup input kosong harus ditolak'

if BACKUP_DIR= STORAGE_SOURCE="$WORK/storage" BACKUP_KEY_FILE="$KEY_FILE" "$ROOT/backup_data.sh" >/dev/null 2>&1; then
    echo 'GAGAL: BACKUP_DIR kosong diterima' >&2
    exit 1
fi

mkdir -p "$WORK/bin"
cat > "$WORK/bin/docker" <<'FAKE_DOCKER'
#!/bin/sh
set -eu
case "$*" in
    *mysqldump*) printf '%s\n' 'CREATE DATABASE synthetic;' ;;
    *mysql*) cat > "$FAKE_DOCKER_CAPTURE/database.sql" ;;
    *tar*) cat > "$FAKE_DOCKER_CAPTURE/storage.tar.gz" ;;
    *) echo 'perintah docker sintetis tidak dikenal' >&2; exit 1 ;;
esac
FAKE_DOCKER
chmod +x "$WORK/bin/docker"
mkdir -p "$WORK/capture"

PATH="$WORK/bin:$PATH" \
BACKUP_DIR="$WORK/backup" \
STORAGE_SOURCE="$WORK/storage" \
BACKUP_KEY_FILE="$KEY_FILE" \
"$ROOT/backup_data.sh" >/dev/null

BACKUP_PATH=
for candidate in "$WORK"/backup/*; do
    if [ -d "$candidate" ]; then
        BACKUP_PATH="$candidate"
    fi
done
[ -n "$BACKUP_PATH" ]
[ -f "$BACKUP_PATH/database.sql.enc" ]
[ -f "$BACKUP_PATH/storage.tar.gz.enc" ]
[ -f "$BACKUP_PATH/manifest.txt" ]
! grep -R 'CREATE DATABASE' "$WORK/backup" >/dev/null

PATH="$WORK/bin:$PATH" \
FAKE_DOCKER_CAPTURE="$WORK/capture" \
BACKUP_DIR="$BACKUP_PATH" \
BACKUP_KEY_FILE="$KEY_FILE" \
CONFIRM_RESTORE=YES \
"$ROOT/restore_data.sh" >/dev/null

grep -q 'CREATE DATABASE synthetic;' "$WORK/capture/database.sql"
tar -tzf "$WORK/capture/storage.tar.gz" | grep -qx './dokumen.txt'

echo 'backup_data.sh dan restore_data.sh: lulus'
