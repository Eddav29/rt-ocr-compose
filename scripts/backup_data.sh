#!/bin/sh
set -eu

: "${BACKUP_DIR:?BACKUP_DIR wajib diisi}"
: "${BACKUP_KEY_FILE:?BACKUP_KEY_FILE wajib diisi}"

[ -r "$BACKUP_KEY_FILE" ] || {
    echo "BACKUP_KEY_FILE tidak dapat dibaca." >&2
    exit 2
}
command -v openssl >/dev/null 2>&1 || {
    echo "openssl diperlukan untuk mengenkripsi backup." >&2
    exit 2
}
command -v tar >/dev/null 2>&1 || {
    echo "tar diperlukan untuk mengarsipkan storage." >&2
    exit 2
}

umask 077
mkdir -p "$BACKUP_DIR"
timestamp=$(date -u '+%Y%m%dT%H%M%SZ')
target="$BACKUP_DIR/$timestamp"
staging="$BACKUP_DIR/.staging-$timestamp-$$"
mkdir "$staging"
trap 'rm -rf "$staging"' EXIT HUP INT TERM

if [ -n "${STORAGE_SOURCE:-}" ]; then
    [ -d "$STORAGE_SOURCE" ] || {
        echo "STORAGE_SOURCE bukan direktori." >&2
        exit 2
    }
    tar -C "$STORAGE_SOURCE" -czf "$staging/storage.tar.gz" .
else
    docker compose exec -T laravel-app tar -C /var/www/html/storage/app/private -czf - . > "$staging/storage.tar.gz"
fi

docker compose exec -T mysql sh -c 'exec mysqldump -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" --single-transaction --routines --triggers --no-tablespaces --databases "$MYSQL_DATABASE"' > "$staging/database.sql"
sed '/SET GLOBAL INNODB_STATS_AUTO_RECALC/d' "$staging/database.sql" > "$staging/database.sql.cleaned"
mv "$staging/database.sql.cleaned" "$staging/database.sql"

openssl enc -aes-256-cbc -pbkdf2 -salt -in "$staging/database.sql" -out "$staging/database.sql.enc" -pass "file:$BACKUP_KEY_FILE"
openssl enc -aes-256-cbc -pbkdf2 -salt -in "$staging/storage.tar.gz" -out "$staging/storage.tar.gz.enc" -pass "file:$BACKUP_KEY_FILE"
printf 'created_at=%s\ndatabase=database.sql.enc\nstorage=storage.tar.gz.enc\n' "$timestamp" > "$staging/manifest.txt"
mkdir "$target"
mv "$staging/database.sql.enc" "$target/database.sql.enc"
mv "$staging/storage.tar.gz.enc" "$target/storage.tar.gz.enc"
mv "$staging/manifest.txt" "$target/manifest.txt"
chmod 600 "$target/database.sql.enc" "$target/storage.tar.gz.enc" "$target/manifest.txt"
rm -rf "$staging"
trap - EXIT HUP INT TERM
printf 'Backup dibuat di %s. Isi backup tidak ditampilkan.\n' "$target"
