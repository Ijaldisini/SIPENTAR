$ErrorActionPreference = 'Stop'

$path = Join-Path (Get-Location) 'lib/views/dashboard/dashboard_view.dart'
if (-not (Test-Path $path)) {
    throw "File tidak ditemukan: $path"
}

$content = [System.IO.File]::ReadAllText($path)
$oldText = "'Lihat detail keuangan & stok',"
$newText = "_isOwner ? 'Lihat detail keuangan & stok' : 'Lihat manajemen stok',"

$count = ([regex]::Matches($content, [regex]::Escape($oldText))).Count
if ($count -eq 0) {
    if ($content.Contains($newText)) {
        Write-Host 'Label Dashboard sudah diperbarui.'
        exit 0
    }
    throw 'Teks label lama tidak ditemukan. Tidak ada file yang diubah.'
}
if ($count -ne 1) {
    throw "Ditemukan $count kemunculan label; pembaruan dibatalkan agar tidak mengubah bagian yang salah."
}

$content = $content.Replace($oldText, $newText)
$encoding = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText($path, $content, $encoding)
Write-Host 'Label Dashboard untuk Pegawai sudah diubah menjadi Lihat manajemen stok.'
