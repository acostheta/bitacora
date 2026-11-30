param(
    [string[]]$FlutterArgs = @()
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $root ".env"

if (-not (Test-Path $envFile)) {
    throw "No existe .env. Copia .env.example a .env y completa las claves."
}

$values = @{}
Get-Content -LiteralPath $envFile | ForEach-Object {
    $line = $_.Trim()
    if (-not $line -or $line.StartsWith("#") -or -not $line.Contains("=")) { return }
    $parts = $line.Split("=", 2)
    $values[$parts[0].Trim()] = $parts[1].Trim().Trim('"').Trim("'")
}

$url = $values["SUPABASE_URL"]
$anon = $values["SUPABASE_ANON_KEY"]

if (-not $url -or -not $anon) {
    throw "Faltan SUPABASE_URL o SUPABASE_ANON_KEY en .env."
}

Push-Location $root
try {
    flutter run `
        --dart-define=SUPABASE_URL=$url `
        --dart-define=SUPABASE_ANON_KEY=$anon `
        @FlutterArgs
} finally {
    Pop-Location
}
