# Backup dan restore data

Script ini menangani dua sumber data penting:

- dump database MySQL;
- storage privat Laravel (`storage/app/private`), termasuk dokumen identitas dan layanan.

## Persiapan

Simpan passphrase backup pada file yang hanya dapat dibaca operator. File passphrase tidak boleh berada di Git, image, atau log. `BACKUP_DIR` harus menunjuk ke storage eksternal yang memiliki retensi dan salinan berbeda dari host aplikasi.

## Membuat backup

Jalankan dari direktori Compose:

```sh
BACKUP_DIR=/mnt/backup/rt-ocr \
BACKUP_KEY_FILE=/run/secrets/rt-ocr-backup-key \
sh scripts/backup_data.sh
```

Setiap eksekusi membuat direktori UTC bertimestamp yang berisi:

- `database.sql.enc` — dump MySQL terenkripsi;
- `storage.tar.gz.enc` — arsip storage privat terenkripsi;
- `manifest.txt` — waktu dan nama artefak, tanpa isi data.

Backup lama tidak ditimpa. Retensi dan replikasi ke lokasi berbeda dikelola oleh storage backup/operator; jangan menganggap named volume sebagai backup.

## Restore

Restore bersifat destruktif terhadap database dan storage tujuan. Hentikan penulisan aplikasi/queue terlebih dahulu dan gunakan instance terisolasi untuk latihan restore:

```sh
BACKUP_DIR=/mnt/backup/rt-ocr/20261208T120000Z \
BACKUP_KEY_FILE=/run/secrets/rt-ocr-backup-key \
CONFIRM_RESTORE=YES \
sh scripts/restore_data.sh
```

Setelah restore, operator wajib memeriksa foreign key, jumlah data, file privat, permission, dan kemampuan aplikasi membaca data. Script tidak menjalankan migration, seed, atau mengubah source code.
