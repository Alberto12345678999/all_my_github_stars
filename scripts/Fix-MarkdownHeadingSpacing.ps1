param(
    [string]$Path = ".",
    [switch]$Recurse
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Test-IsHeadingLine {
    param(
        [string]$Line
    )

    return $Line -match '^(#{1,6})\s+\S'
}

function Test-IsBlankLine {
    param(
        [string]$Line
    )

    return [string]::IsNullOrWhiteSpace($Line)
}

function Update-HeadingSpacing {
    param(
        [string[]]$Lines
    )

    $result = New-Object System.Collections.Generic.List[string]
    $inFence = $false

    for ($index = 0; $index -lt $Lines.Count; $index++) {
        $line = $Lines[$index]

        if ($line -match '^```' -or $line -match '^~~~') {
            $inFence = -not $inFence
            $result.Add($line)
            continue
        }

        if ($inFence -or -not (Test-IsHeadingLine -Line $line)) {
            $result.Add($line)
            continue
        }

        if ($result.Count -gt 0 -and -not (Test-IsBlankLine -Line $result[$result.Count - 1])) {
            $result.Add('')
        }

        $result.Add($line)

        $nextLine = $null
        if ($index + 1 -lt $Lines.Count) {
            $nextLine = $Lines[$index + 1]
        }

        if ($null -ne $nextLine -and -not (Test-IsBlankLine -Line $nextLine)) {
            $result.Add('')
        }
    }

    while ($result.Count -gt 0 -and (Test-IsBlankLine -Line $result[$result.Count - 1])) {
        $result.RemoveAt($result.Count - 1)
    }

    return $result
}

if (Test-Path -Path $Path -PathType Leaf) {
    $files = @(Get-Item -Path $Path)
}
else {
    $searchOptions = @{
        Path   = $Path
        Filter = '*.md'
        File   = $true
    }

    if ($Recurse) {
        $searchOptions.Recurse = $true
    }

    $files = Get-ChildItem @searchOptions
}

foreach ($file in $files) {
    $original = Get-Content -Path $file.FullName
    $updated = Update-HeadingSpacing -Lines $original

    if (($original -join "`n") -ne ($updated -join "`n")) {
        Set-Content -Path $file.FullName -Value $updated -Encoding utf8
        Write-Host "Updated $($file.FullName)"
    }
    else {
        Write-Host "Unchanged $($file.FullName)"
    }
}