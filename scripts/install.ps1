$ErrorActionPreference = 'Stop'

$Repository = 'moislang/moil'
$Architecture = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
$Platform = switch ($Architecture) {
    'X64' { 'windows-x86_64' }
    'Arm64' { 'windows-aarch64' }
    default { throw "No Moil CLI package for Windows $Architecture." }
}

$Version = $env:MOIL_VERSION
$VersionPattern = '^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(-[0-9A-Za-z.-]+)?$'
if ([string]::IsNullOrWhiteSpace($Version)) {
    $Releases = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repository/releases?per_page=100"
    foreach ($Release in $Releases) {
        if ($Release.draft -ne $false -or $Release.tag_name -cnotlike 'v*') { continue }
        $Candidate = $Release.tag_name.Substring(1)
        if ($Candidate -notmatch $VersionPattern) { continue }
        $File = "moil-$Candidate-$Platform.zip"
        $Uploaded = @($Release.assets | Where-Object { $_.state -ceq 'uploaded' } | ForEach-Object { $_.name })
        if ($Uploaded -ccontains $File -and $Uploaded -ccontains "$File.sha256") {
            $Version = $Candidate
            break
        }
    }
}
if ([string]::IsNullOrWhiteSpace($Version)) {
    throw "No published Moil archive and checksum for $Platform."
}
$Version = $Version -replace '^v', ''
if ($Version -notmatch $VersionPattern) {
    throw "Invalid Moil version: $Version"
}

$Archive = "moil-$Version-$Platform.zip"
$BaseUrl = "https://github.com/$Repository/releases/download/v$Version/$Archive"
$TemporaryDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$InstallDirectory = if ([string]::IsNullOrWhiteSpace($env:MOIL_INSTALL_DIR)) {
    Join-Path $env:LOCALAPPDATA 'Moislang\bin'
} else {
    $env:MOIL_INSTALL_DIR
}

$Stage = Join-Path $InstallDirectory ('.moil-install-' + [guid]::NewGuid().ToString())
try {
    New-Item -ItemType Directory -Force -Path $TemporaryDirectory, $InstallDirectory | Out-Null
    $ArchivePath = Join-Path $TemporaryDirectory $Archive
    $ChecksumPath = "$ArchivePath.sha256"
    Invoke-WebRequest -Uri $BaseUrl -OutFile $ArchivePath
    Invoke-WebRequest -Uri "$BaseUrl.sha256" -OutFile $ChecksumPath

    $ExpectedHash = (Get-Content -Raw $ChecksumPath).Trim().Split(' ')[0].ToLowerInvariant()
    $ActualHash = (Get-FileHash -Algorithm SHA256 $ArchivePath).Hash.ToLowerInvariant()
    if ($ActualHash -ne $ExpectedHash) {
        throw "Checksum verification failed for $Archive."
    }

    Expand-Archive -LiteralPath $ArchivePath -DestinationPath $TemporaryDirectory -Force
    New-Item -ItemType Directory -Path $Stage | Out-Null
    $Launcher = Join-Path $Stage 'moil.exe'
    Copy-Item -LiteralPath (Join-Path $TemporaryDirectory 'moil.exe') -Destination $Launcher
    # Preserve standalone archives. New launchers select an immutable payload
    # by version, so an upgrade can finish copying before activation.
    if (Test-Path -LiteralPath (Join-Path $TemporaryDirectory 'moil-dist')) {
        $Payload = Join-Path $TemporaryDirectory "moil-dist\$Version"
        $Target = Join-Path $InstallDirectory "moil-dist\$Version"
        foreach ($Item in 'moil-core.exe', 'manifest.json', 'library\moislang.properties') {
            if (!(Test-Path -LiteralPath (Join-Path $Payload $Item) -PathType Leaf)) {
                throw "Incomplete compiler distribution for $Version"
            }
        }
        if (Test-Path -LiteralPath $Target) {
            foreach ($File in Get-ChildItem -LiteralPath $Payload -File -Recurse) {
                $Destination = Join-Path $Target $File.FullName.Substring($Payload.Length + 1)
                if (!(Test-Path -LiteralPath $Destination -PathType Leaf) -or
                    (Get-FileHash -LiteralPath $File.FullName).Hash -ne (Get-FileHash -LiteralPath $Destination).Hash) {
                    throw "Conflicting compiler distribution at $Target"
                }
            }
        } else {
            New-Item -ItemType Directory -Force -Path (Join-Path $InstallDirectory 'moil-dist') | Out-Null
            Copy-Item -Recurse -LiteralPath $Payload -Destination (Join-Path $Stage 'payload')
            Move-Item -LiteralPath (Join-Path $Stage 'payload') -Destination $Target
        }
    }
    $Driver = Join-Path $TemporaryDirectory 'moil.ps1'
    if (Test-Path -LiteralPath $Driver) {
        Copy-Item -Force $Driver (Join-Path $InstallDirectory 'moil.ps1')
    }
    Move-Item -Force -LiteralPath $Launcher -Destination (Join-Path $InstallDirectory 'moil.exe')

    if ($env:MOIL_NO_MODIFY_PATH -eq '1') { return }
    $UserPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    $PathEntries = @($UserPath -split ';' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    if (-not ($PathEntries | Where-Object { $_.TrimEnd('\') -ieq $InstallDirectory.TrimEnd('\') })) {
        $UpdatedPath = (@($PathEntries) + $InstallDirectory) -join ';'
        [Environment]::SetEnvironmentVariable('Path', $UpdatedPath, 'User')
    }
    if (($env:Path -split ';' | Where-Object { $_.TrimEnd('\') -ieq $InstallDirectory.TrimEnd('\') }).Count -eq 0) {
        $env:Path = "$InstallDirectory;$env:Path"
    }
    Write-Host "Installed Moil $Version at $(Join-Path $InstallDirectory 'moil.exe')"
    Write-Host 'Run: moil --help'
} finally {
    if (Test-Path -LiteralPath $Stage) { Remove-Item -Recurse -Force -LiteralPath $Stage }
    Remove-Item -Recurse -Force $TemporaryDirectory -ErrorAction SilentlyContinue
}
