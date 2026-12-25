# Isolate network and install in a temporary directory without modifying PATH.
$ErrorActionPreference = 'Stop'
$installer = Join-Path $PSScriptRoot 'install.ps1'
$temporary = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$originalDirectory = $env:MOIL_INSTALL_DIR
$originalVersion = $env:MOIL_VERSION
$originalPathFlag = $env:MOIL_NO_MODIFY_PATH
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
    Set-Content -LiteralPath (Join-Path $DestinationPath 'moil.exe') -Value 'launcher'
    if ($standalone) { return }
    $payload = Join-Path $DestinationPath 'moil-dist\0.1.0-preview.8'
    New-Item -ItemType Directory -Path "$payload\library" -Force | Out-Null
    Set-Content -LiteralPath "$payload\library\moislang.properties" -Value 'project.version = 0.1.0'
    Set-Content -LiteralPath "$payload\manifest.json" -Value '{}'
    Set-Content -LiteralPath "$payload\moil-core.exe" -Value 'compiler'
}
function Assert-InstallResult($expected) {
    try { & $installer; throw 'Unexpected installation' }
    catch { if ($_.Exception.Message -ne $expected) { throw } }
}
try {
    $env:MOIL_INSTALL_DIR = $temporary
    $env:MOIL_NO_MODIFY_PATH = '1'
    $env:MOIL_VERSION = $null
    $empty = $corrupt = $false
    $standalone = $true
    & $installer
    if ($requests.Count -ne 3) { throw 'Expected only two downloads after discovery' }
    if (!(Test-Path "$temporary\moil.exe")) { throw 'Missing standalone executable' }
    $standalone = $false
    & $installer
    & $installer
    $target = Join-Path $temporary 'moil-dist\0.1.0-preview.8'
    if (!(Test-Path "$target\library\moislang.properties")) { throw 'Missing library' }
    Set-Content -LiteralPath "$target\manifest.json" -Value 'local edits'
    Assert-InstallResult "Conflicting compiler distribution at $target"
    if ((Get-Content -LiteralPath "$target\manifest.json") -ne 'local edits') { throw 'Overwrote conflict' }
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
    Write-Host 'PASS standalone, versioned install, reinstall, conflicts, pin and checksum failure'
} finally {
    $env:MOIL_INSTALL_DIR = $originalDirectory
    $env:MOIL_VERSION = $originalVersion
    $env:MOIL_NO_MODIFY_PATH = $originalPathFlag
    if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force -Recurse }
}
