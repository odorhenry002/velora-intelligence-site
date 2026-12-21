$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root
if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw "Node.js 20 or later is required. Install it from https://nodejs.org/." }
$version = [version]((node -p "process.versions.node").Trim())
if ($version.Major -lt 20) { throw "Node.js 20 or later is required. Detected $version." }
if (-not (Test-Path ".env")) {
  $url = Read-Host "Supabase project URL (Enter for Velora default)"
  if ([string]::IsNullOrWhiteSpace($url)) { $url = "https://gecptrxvdjwdtlktmmry.supabase.co" }
  $key = Read-Host "Public Supabase publishable key (press Enter to use the Velora public key)"
  if ([string]::IsNullOrWhiteSpace($key)) { $key = "sb_publishable_WrQjDmjWUQJBhOsvDK_jpg_gG_dIoJM" }
  if ([string]::IsNullOrWhiteSpace($key) -or $key -match "service_role|secret") { throw "A public publishable key is required. Never enter a service-role or secret key." }
  @("SUPABASE_URL=$url","SUPABASE_PUBLISHABLE_KEY=$key","POLL_SECONDS=30") | Set-Content -Encoding ascii ".env"
}
npm install
npx playwright install chromium
npm run build
npm test
Write-Host "Setup complete. Start Velora with: npm start" -ForegroundColor Green
