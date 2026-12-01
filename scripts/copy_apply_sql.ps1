param(
    [string]$ProjectRef = "owwworznnpayxzapqffd"
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$sqlFile = Join-Path $root "supabase\apply_all.sql"

if (-not (Test-Path $sqlFile)) {
    throw "No existe supabase/apply_all.sql"
}

$sql = Get-Content -LiteralPath $sqlFile -Raw
Set-Clipboard -Value $sql

$url = "https://supabase.com/dashboard/project/$ProjectRef/sql/new"
Start-Process $url

Write-Host "SQL copiado al portapapeles."
Write-Host "Se abrió el SQL Editor de Supabase."
Write-Host "Pega el SQL, ejecuta Run y avisa cuando termine."
