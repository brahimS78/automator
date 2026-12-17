# Charge dans Podman (Windows / Podman Desktop) les images Automator
# Core Services 4.1.9 P1 + Frontend 1.7.6, fournies une par fichier dans images\.
# Usage : .\load_images_podman.ps1 [-Files automator-frontend-1.7.6.tar.gz, ...]
#   sans -Files : toutes les images listées dans images\images.txt
param(
    [string[]]$Files
)
$ErrorActionPreference = 'Stop'
$dir = Join-Path $PSScriptRoot 'images'
$list = Join-Path $dir 'images.txt'

if (-not (Get-Command podman -ErrorAction SilentlyContinue)) { throw "podman n'est pas installé ou pas dans le PATH" }
if (-not (Test-Path $list)) { throw "Liste introuvable : $list" }

# La machine Podman doit tourner
podman machine start 2>$null | Out-Null

$map = @{}
foreach ($line in Get-Content $list | Where-Object { $_.Trim() }) { $f, $img = $line -split '\s+', 2; $map[$f] = $img }
$sums = @{}
foreach ($line in Get-Content (Join-Path $dir 'SHA256SUMS') | Where-Object { $_.Trim() }) { $h, $f = $line -split '\s+\*?', 2; $sums[$f] = $h.ToLower() }

if (-not $Files) { $Files = @(Get-Content $list | Where-Object { $_.Trim() } | ForEach-Object { ($_ -split '\s+')[0] }) }

$missing = 0
foreach ($f in $Files) {
    $f = Split-Path $f -Leaf
    if (-not $map.ContainsKey($f)) { throw "$f absent de images.txt" }
    $path = Join-Path $dir $f
    if (-not (Test-Path $path)) { throw "Fichier introuvable : $path" }
    if ((Get-Item $path).Length -lt 1024) { throw "$f n'est qu'un pointeur Git LFS. Lancer : git lfs pull" }

    Write-Host ">>> $f"
    $actual = (Get-FileHash $path -Algorithm SHA256).Hash.ToLower()
    if ($sums[$f] -ne $actual) { throw "SHA-256 différent pour $f" }
    Write-Host '  SHA-256 OK'

    podman load -q -i $path
    if ($LASTEXITCODE -ne 0) { throw "podman load a échoué pour $f" }

    podman image exists $map[$f]
    if ($LASTEXITCODE -eq 0) { Write-Host "  OK       $($map[$f])" } else { Write-Host "  MANQUANT $($map[$f])"; $missing++ }
}
if ($missing) { throw "$missing image(s) manquante(s)" }
Write-Host ">>> Terminé : $($Files.Count) image(s) chargée(s). Les docker-compose Axway se lancent avec 'podman compose'."
