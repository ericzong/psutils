# Run with pwsh -NoProfile -File tests/scoopcc.tests.ps1
$ErrorActionPreference = 'Stop'
$oldScoop = $env:SCOOP
$root = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$cache = New-Item -ItemType Directory -Path (Join-Path $root 'cache') -Force
try {
    $env:SCOOP = $root
    $files = @(
        'editor#1.0#abc1234.zip'
        'editor#2.0#abc2345.zip'
        'editor#1.0#abc3456.zip'
        'editor#2.0#abc4567.zip'
        'other#1.0#https_example.org_x86.exe'
        'other#1.0#https_example.org_x64.exe'
        'unrelated.zip'
    )
    $stamp = [DateTime]::UtcNow.AddMinutes(-10)
    for ($i = 0; $i -lt $files.Count; $i++) {
        $file = New-Item -ItemType File -Path (Join-Path $cache.FullName $files[$i])
        $file.LastWriteTimeUtc = $stamp.AddMinutes($i)
    }

    $expected = $files[1,3,4,5,6]
    foreach ($run in 1..2) {
        & (Join-Path $PSScriptRoot '../scoopcc.ps1')
        $actual = Get-ChildItem -LiteralPath $cache.FullName -File -Name
        if (Compare-Object $expected $actual) {
            throw "Unexpected cache after run $run. Found $actual"
        }
    }
}
finally {
    $env:SCOOP = $oldScoop
    Remove-Item -LiteralPath $root -Recurse -Force
}
