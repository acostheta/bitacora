param(
    [switch]$Build
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

Push-Location $root
try {
    python scripts/setup_backoffice_env.py

    Set-Location backoffice
    if (-not (Test-Path "node_modules")) {
        npm install
    }

    if ($Build) {
        npm run build
        npm start
    } else {
        npm run dev
    }
} finally {
    Pop-Location
}
