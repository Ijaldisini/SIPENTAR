$ErrorActionPreference = 'Stop'

$registerView = Join-Path (Get-Location) 'lib\views\register\register_view.dart'
$registerDirectory = Join-Path (Get-Location) 'lib\views\register'

if (Test-Path $registerView) {
    Remove-Item $registerView -Force
    Write-Host 'Removed lib/views/register/register_view.dart'
} else {
    Write-Host 'RegisterView file was not found; it may already be removed.'
}

if (Test-Path $registerDirectory) {
    $remainingItems = Get-ChildItem $registerDirectory -Force
    if ($remainingItems.Count -eq 0) {
        Remove-Item $registerDirectory -Force
        Write-Host 'Removed empty lib/views/register directory'
    } else {
        Write-Host 'Register directory kept because it contains other files:'
        $remainingItems | Select-Object -ExpandProperty Name
    }
}
