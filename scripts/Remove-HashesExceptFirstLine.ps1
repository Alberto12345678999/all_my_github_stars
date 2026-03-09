param(
    [string]$Path = (Join-Path -Path $PSScriptRoot -ChildPath '..\My_Repo_Stars_Syntax_Highlight.md')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not (Test-Path -Path $Path -PathType Leaf)) {
    throw "File not found: $Path"
}

$fullPath = (Resolve-Path -Path $Path).Path
$lines = Get-Content -Path $fullPath

if ($lines.Count -eq 0) {
    Write-Host "Unchanged $fullPath"
    return
}

$updated = New-Object System.Collections.Generic.List[string]

$firstLine = $lines[0]
$firstHashIndex = $firstLine.IndexOf('#')

if ($firstHashIndex -lt 0) {
    $updated.Add($firstLine)
}
else {
    $prefix = $firstLine.Substring(0, $firstHashIndex)
    $suffix = $firstLine.Substring($firstHashIndex + 1) -replace '#', ''
    $updated.Add($prefix + '#' + $suffix)
}

for ($index = 1; $index -lt $lines.Count; $index++) {
    $updated.Add(($lines[$index] -replace '#', ''))
}

if (($lines -join "`n") -ne ($updated -join "`n")) {
    Set-Content -Path $fullPath -Value $updated -Encoding utf8
    Write-Host "Updated $fullPath"
}
else {
    Write-Host "Unchanged $fullPath"
}