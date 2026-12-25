# PowerShell host for Windows seed builds without directory enumeration.
# Keep the checkout untouched. The compiler validates and sorts the file names.
$ErrorActionPreference = 'Stop'
$compiler = Join-Path $PSScriptRoot 'moil.exe'
$manifest = $null
$previous = $env:MOIL_TEST_MANIFEST
try {
    if ($args.Count -gt 0 -and $args[0] -ceq 'test') {
        $directory = '.'
        for ($index = 1; $index -lt $args.Count; $index++) {
            if ($args[$index] -in '--report', '--filter') { $index++; continue }
            if (!$args[$index].StartsWith('-')) { $directory = $args[$index] }
        }
        if ((Test-Path -LiteralPath $directory -PathType Container) -and
            !(Test-Path -LiteralPath (Join-Path $directory 'tests.list'))) {
            $manifest = [IO.Path]::GetTempFileName()
            [string[]]$names = @(Get-ChildItem -LiteralPath $directory -File -Force |
                Where-Object { $_.Name.EndsWith('.test.moi', [StringComparison]::Ordinal) } |
                Select-Object -ExpandProperty Name)
            [IO.File]::WriteAllLines($manifest, $names, [Text.UTF8Encoding]::new($false))
            $env:MOIL_TEST_MANIFEST = $manifest
        }
    }
    & $compiler @args
    $status = $LASTEXITCODE
} finally {
    $env:MOIL_TEST_MANIFEST = $previous
    if ($manifest) { Remove-Item -LiteralPath $manifest -Force }
}
exit $status
