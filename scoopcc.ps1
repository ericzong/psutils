#v1.1.0
<#
.SYNOPSIS
Scoop cache clear tool.
.DESCRIPTION
Keep every file for the most recently downloaded version of each app.
.PARAMETER CleanPersist
If specified, also remove orphan directories in the persist folder
(i.e. apps that are no longer installed).
#>
param(
    [Alias('p')]
    [switch]$CleanPersist
)
if([String]::IsNullOrEmpty($env:SCOOP))
{
    Write-Error 'There is no $env:SCOOP.'
    Exit 1
}

$cacheDir=Join-Path $env:SCOOP cache
if(!(Test-Path $cacheDir -PathType Container))
{
    Write-Error "Cache dir[$cacheDir] not exist."
    Exit 1
}

# temp file extensions
$tempExtList = $('.txt', '.aria2', '.download')

# delete temp file
foreach($ext in $tempExtList)
{
    Remove-Item (Join-Path $cacheDir "*$ext") -Force
}

# Scoop names files app#version#download. One version may have several
# downloads (for example, 32-bit and 64-bit installers).
$entries = foreach($file in Get-ChildItem -LiteralPath $cacheDir -File)
{
    if($tempExtList -contains $file.Extension) {
        Write-Warning "Could not delete temporary file [$($file.Name)]."
        continue
    }

    $parts = $file.Name -split '#', 3
    if($parts.Count -ne 3 -or !$parts[0] -or !$parts[1] -or !$parts[2]) {
        continue
    }

    [pscustomobject]@{
        App = $parts[0]
        Version = $parts[1]
        File = $file
    }
}

$hasChange=$false
foreach($app in ($entries | Group-Object -Property App))
{
    $newest = $app.Group |
        Sort-Object { $_.File.LastWriteTimeUtc } -Descending |
        Select-Object -First 1
    foreach($entry in $app.Group) {
        if($entry.Version -eq $newest.Version) {
            continue
        }
        Remove-Item -LiteralPath $entry.File.FullName -Force
        Write-Host "[old version] $($entry.App)@$($entry.Version) deleted"
        $hasChange=$true
    }
}

if(!$hasChange) {
    Write-Host "No change" -ForegroundColor Green
}

# ----- clean persist dir (-p) -----
if($CleanPersist) {
    $persistDir = Join-Path $env:SCOOP persist
    $appsDir    = Join-Path $env:SCOOP apps

    if(!(Test-Path $persistDir -PathType Container)) {
        Write-Warning "Persist dir[$persistDir] not exist, skip."
    } elseif(!(Test-Path $appsDir -PathType Container)) {
        Write-Warning "Apps dir[$appsDir] not exist, skip persist clean."
    } else {
        $persistHasChange = $false
        foreach($persistItem in Get-ChildItem $persistDir -Directory) {
            $appPath = Join-Path $appsDir $persistItem.Name
            if(!(Test-Path $appPath -PathType Container)) {
                Remove-Item $persistItem.FullName -Recurse -Force
                Write-Host "[persist] $($persistItem.Name) deleted (app not installed)" -ForegroundColor Yellow
                $persistHasChange = $true
            }
        }
        if(!$persistHasChange) {
            Write-Host "Persist: no orphan dirs found" -ForegroundColor Green
        }
    }
}
