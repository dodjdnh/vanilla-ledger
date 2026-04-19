param(
  [string]$HostIp = "49.235.184.124",
  [string]$User = "ubuntu",
  [int]$Port = 22
)

$ErrorActionPreference = "Stop"

$ProjectDir = $PSScriptRoot
$LocalIndex = Join-Path $ProjectDir "index.html"
$LocalServer = Join-Path $ProjectDir "server.js"

if (-not (Test-Path $LocalIndex)) {
  throw "Cannot find index.html at $LocalIndex"
}

if (-not (Test-Path $LocalServer)) {
  throw "Cannot find server.js at $LocalServer"
}

$Remote = "$User@$HostIp"
$TempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("ledger-deploy-" + [System.Guid]::NewGuid().ToString("N"))
$ServiceFile = Join-Path $TempDir "ledger-api.service"
$NginxFile = Join-Path $TempDir "ledger-nginx.conf"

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

New-Item -ItemType Directory -Path $TempDir | Out-Null

try {
  $Utf8NoBom = New-Object System.Text.UTF8Encoding $False
  [System.IO.File]::WriteAllText($ServiceFile, @"
[Unit]
Description=Ledger API
After=network.target

[Service]
Type=simple
User=$User
Environment=NODE_ENV=production
Environment=PORT=3001
Environment=LEDGER_DATA_DIR=/var/lib/ledger
ExecStart=/usr/bin/node /opt/ledger/server.js
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
"@, $Utf8NoBom)

  [System.IO.File]::WriteAllText($NginxFile, @"
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name _;

    root /var/www/html;
    index index.html;

    location /api/records {
        proxy_pass http://127.0.0.1:3001/api/records;
        proxy_http_version 1.1;
        proxy_set_header Host `$host;
        proxy_set_header X-Real-IP `$remote_addr;
        proxy_set_header X-Forwarded-For `$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto `$scheme;
    }

    location / {
        try_files `$uri `$uri/ /index.html;
    }
}
"@, $Utf8NoBom)

  Write-Host "Deploying persistent ledger app to $Remote"

  Invoke-Step "Creating remote temp directory..." {
    ssh -p $Port $Remote "rm -rf /tmp/ledger-deploy && mkdir -p /tmp/ledger-deploy"
  }

  Invoke-Step "Uploading files..." {
    scp -P $Port $LocalIndex $LocalServer $ServiceFile $NginxFile "${Remote}:/tmp/ledger-deploy/"
  }

  Invoke-Step "Installing app, service, and nginx config..." {
    ssh -p $Port $Remote "command -v node >/dev/null 2>&1 || { echo 'Node.js is not installed. Run: sudo apt update && sudo apt install -y nodejs'; exit 127; }; sudo mkdir -p /opt/ledger /var/lib/ledger /var/www/html; sudo cp /tmp/ledger-deploy/index.html /var/www/html/index.html; sudo cp /tmp/ledger-deploy/server.js /opt/ledger/server.js; sudo cp /tmp/ledger-deploy/ledger-api.service /etc/systemd/system/ledger-api.service; sudo cp /tmp/ledger-deploy/ledger-nginx.conf /etc/nginx/sites-available/ledger; sudo ln -sf /etc/nginx/sites-available/ledger /etc/nginx/sites-enabled/ledger; sudo rm -f /etc/nginx/sites-enabled/default; sudo chown root:root /opt/ledger/server.js /var/www/html/index.html /etc/systemd/system/ledger-api.service /etc/nginx/sites-available/ledger; sudo chown -R ${User}:${User} /var/lib/ledger; sudo systemctl daemon-reload; sudo systemctl enable --now ledger-api; sudo nginx -t; sudo systemctl reload nginx"
  }

  Invoke-Step "Checking API..." {
    ssh -p $Port $Remote "curl -fsS http://127.0.0.1:3001/api/records >/dev/null && curl -fsS http://127.0.0.1/api/records >/dev/null"
  }

  Write-Host ""
  Write-Host "Persistent deployment complete:"
  Write-Host "http://$HostIp"
  Write-Host "Server data file: /var/lib/ledger/records.json"
}
finally {
  if (Test-Path $TempDir) {
    Remove-Item -Recurse -Force $TempDir
  }
}
