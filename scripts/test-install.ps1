# Isolate network and stop at extraction so user PATH remains untouched.
$ErrorActionPreference = 'Stop'
$installer = Join-Path $PSScriptRoot 'install.ps1'
$temporary = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$originalDirectory = $env:MOIL_INSTALL_DIR
$originalVersion = $env:MOIL_VERSION
$hostPlatform = switch ([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()) {
    'X64' { 'windows-x86_64' }
    'Arm64' { 'windows-aarch64' }
    default { throw 'Windows x64 or ARM64 required' }
}
$expectedFile = "moil-0.1.0-preview.8-$hostPlatform.zip"
$requests = [Collections.Generic.List[string]]::new()
function Invoke-RestMethod($Uri) {
    $requests.Add($Uri)
    if ($empty) { return }
    foreach ($tag in '3.0.0', '2.0.0', '0.1.0-preview.9', '0.1.0-preview.8') {
        $fileName = "moil-$tag-$hostPlatform.zip"
        $assets = @(@{name=$fileName; state='uploaded'}, @{name="$fileName.sha256"; state='uploaded'})
        if ($tag -eq '2.0.0') { $assets[1].state = 'starter' }
        if ($tag -eq '0.1.0-preview.9') { $assets = @(@{name="moil-$tag-x86_64.msi"; state='uploaded'}) }
        @{ tag_name="v$tag"; draft=($tag -eq '3.0.0'); assets=$assets }
    }
}
function Invoke-WebRequest($Uri,$OutFile) {
    $requests.Add($Uri)
    if (!$Uri.Contains("/v0.1.0-preview.8/$expectedFile")) { throw 'Pinned archive missing' }
    if ($Uri.EndsWith('.sha256')) {
        $hash = (Get-FileHash -LiteralPath ($OutFile -replace '\.sha256$', '')).Hash
        if ($corrupt) { $hash = 'invalid' }
        Set-Content -LiteralPath $OutFile -Value "$hash  $expectedFile"
    } else { Set-Content -LiteralPath $OutFile -Value 'mock bytes' }
}
function Expand-Archive($LiteralPath,$DestinationPath,[switch]$Force) {
    if ((Split-Path $LiteralPath -Leaf) -cne $expectedFile) { throw 'Wrong archive' }
    throw 'Verified archive'
}
function Assert-InstallResult($expected) {
    try { & $installer; throw 'Unexpected installation' }
    catch { if ($_.Exception.Message -ne $expected) { throw } }
}
try {
    $env:MOIL_INSTALL_DIR = $temporary
    $env:MOIL_VERSION = $null
    $empty = $corrupt = $false
    Assert-InstallResult 'Verified archive'
    if ($requests.Count -ne 3) { throw 'Expected only two downloads after discovery' }
    $requests.Clear()
    $env:MOIL_VERSION = 'v0.1.0-preview.9'
    Assert-InstallResult 'Pinned archive missing'
    if ($requests.Count -ne 1 -or !$requests[0].Contains('/v0.1.0-preview.9/')) { throw 'Version pin ignored' }
    $env:MOIL_VERSION = $null
    $empty = $true
    Assert-InstallResult "No published Moil archive and checksum for $hostPlatform."
    $corrupt = $true
    $env:MOIL_VERSION = '0.1.0-preview.8'
    Assert-InstallResult "Checksum verification failed for $expectedFile."
    Write-Host 'PASS release selection, exact pin and checksum failure'
} finally {
    $env:MOIL_INSTALL_DIR = $originalDirectory
    $env:MOIL_VERSION = $originalVersion
    if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary }
}
