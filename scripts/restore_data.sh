#!/bin/sh
set -eu

: "${BACKUP_DIR:?BACKUP_DIR wajib diisi}"
: "${BACKUP_KEY_FILE:?BACKUP_KEY_FILE wajib diisi}"

[ "${CONFIRM_RESTORE:-}" = YES ] || {
    echo "Restore bersifat destruktif. Set CONFIRM_RESTORE=YES untuk melanjutkan." >&2
    exit 2
}
[ -r "$BACKUP_KEY_FILE" ] || {
    echo "BACKUP_KEY_FILE tidak dapat dibaca." >&2
    exit 2
}
[ -r "$BACKUP_DIR/database.sql.enc" ] || {
    echo "database.sql.enc tidak ditemukan." >&2
    exit 2
}
[ -r "$BACKUP_DIR/storage.tar.gz.enc" ] || {
    echo "storage.tar.gz.enc tidak ditemukan." >&2
    exit 2
}
command -v openssl >/dev/null 2>&1 || {
    echo "openssl diperlukan untuk membuka backup." >&2
    exit 2
}

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT HUP INT TERM

openssl enc -d -aes-256-cbc -pbkdf2 -in "$BACKUP_DIR/database.sql.enc" -pass "file:$BACKUP_KEY_FILE" \
    > "$WORK/database.sql"
docker compose exec -T mysql sh -c 'exec mysql -u"$MYSQL_USER" -p"$MYSQL_PASSWORD"' < "$WORK/database.sql"
openssl enc -d -aes-256-cbc -pbkdf2 -in "$BACKUP_DIR/storage.tar.gz.enc" -pass "file:$BACKUP_KEY_FILE" \
    > "$WORK/storage.tar.gz"
docker compose exec -T laravel-app tar -xzf - -C /var/www/html/storage/app/private < "$WORK/storage.tar.gz"
printf 'Restore selesai. Verifikasi aplikasi dan permission storage secara manual.\n'
