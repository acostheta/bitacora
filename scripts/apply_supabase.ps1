param(
    [switch]$SkipSeed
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
$token = $values["SUPABASE_ACCESS_TOKEN"]
$dbPassword = $values["SUPABASE_DB_PASSWORD"]

if (-not $url) { throw "Falta SUPABASE_URL en .env." }
if (-not $token -and -not $dbPassword) {
    throw "Agrega SUPABASE_ACCESS_TOKEN o SUPABASE_DB_PASSWORD en .env para aplicar migraciones."
}

$ref = ([Uri]$url).Host.Split(".")[0]
if ($token) { $env:SUPABASE_ACCESS_TOKEN = $token }

Push-Location $root
try {
    supabase link --project-ref $ref --yes

    if ($dbPassword) {
        supabase db push --password $dbPassword
    } else {
        supabase db push
    }

    if (-not $SkipSeed) {
        python scripts/seed_demo_users.py
    }
} finally {
    Pop-Location
}
