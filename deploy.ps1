param(
  [string]$HostIp = "49.235.184.124",
  [string]$User = "root",
  [int]$Port = 22,
  [string]$RemotePath = "/var/www/html/index.html",
  [switch]$ReloadNginx
)

$ErrorActionPreference = "Stop"

$LocalFile = Join-Path $PSScriptRoot "index.html"

if (-not (Test-Path $LocalFile)) {
  throw "Cannot find index.html at $LocalFile"
}

$Remote = "$User@$HostIp"
$RemoteDir = $RemotePath -replace "/[^/]+$", ""

function Invoke-Step {
  param(
    [string]$Name,
    [scriptblock]$Command
  )

  Write-Host $Name
  & $Command
  if ($LASTEXITCODE -ne 0) {
    throw "$Name failed with exit code $LASTEXITCODE"
  }
}

Write-Host "Deploying $LocalFile to ${Remote}:$RemotePath"

Invoke-Step "Preparing remote directory..." {
  ssh -p $Port $Remote "test -d '$RemoteDir' && test -w '$RemoteDir'"
}

Invoke-Step "Uploading index.html..." {
  scp -P $Port $LocalFile "${Remote}:$RemotePath"
}

if ($ReloadNginx) {
  Invoke-Step "Checking nginx and reloading service..." {
    ssh -p $Port $Remote "command -v nginx >/dev/null 2>&1 || { echo 'nginx is not installed. Run: sudo apt update && sudo apt install -y nginx'; exit 127; }; sudo nginx -t && sudo systemctl reload nginx"
  }
}

Write-Host ""
Write-Host "Deployment complete:"
Write-Host "http://$HostIp"
