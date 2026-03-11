param(
    [string]$InputPath = (Join-Path -Path $PSScriptRoot -ChildPath '..\My_Repo_Stars_-_Joined.md'),
    [string]$MarkdownOutputPath = (Join-Path -Path $PSScriptRoot -ChildPath '..\My_Repo_Stars_Syntax_Highlight.md'),
    [string]$CsvOutputPath = (Join-Path -Path $PSScriptRoot -ChildPath '..\My_Repo_Stars_Syntax_Highlight.csv'),
    [string]$OutputHeading = 'My Repo Stars Syntax Highlight'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Test-IsRepoName {
    param(
        [string]$Line
    )

    return $Line -match '^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$'
}

function Test-IsStarLine {
    param(
        [string]$Line
    )

    return $Line -match '^⭐\s+\S+'
}

function Test-LooksLikeLanguage {
    param(
        [string]$Line
    )

    return $Line -cmatch '[A-Z]'
}

function Get-RequiredLine {
    param(
        [string[]]$Lines,
        [int]$Index,
        [string]$Label
    )

    if ($Index -ge $Lines.Count) {
        throw "Unexpected end of file while reading $Label."
    }

    $value = $Lines[$Index].Trim()

    if ([string]::IsNullOrWhiteSpace($value)) {
        throw "Expected $Label at line $($Index + 1), but the line was blank."
    }

    return $value
}

if (-not (Test-Path -Path $InputPath -PathType Leaf)) {
    throw "Input file not found: $InputPath"
}

$resolvedInputPath = (Resolve-Path -Path $InputPath).Path
$rawLines = Get-Content -Path $resolvedInputPath
$lines = New-Object System.Collections.Generic.List[string]

foreach ($rawLine in $rawLines) {
    $trimmedLine = $rawLine.Trim()

    if (-not [string]::IsNullOrWhiteSpace($trimmedLine)) {
        $lines.Add($trimmedLine)
    }
}

if ($lines.Count -eq 0) {
    throw "Input file is empty: $resolvedInputPath"
}

$index = 0

if ($lines[$index] -match '^#\s+') {
    $index++
}

$entries = New-Object System.Collections.Generic.List[object]

while ($index -lt $lines.Count) {
    $name = Get-RequiredLine -Lines $lines -Index $index -Label 'repository name'

    if (-not (Test-IsRepoName -Line $name)) {
        throw "Expected a repository name at line $($index + 1), got '$name'."
    }

    $index++

    $stars = Get-RequiredLine -Lines $lines -Index $index -Label "stars for $name"
    if (-not (Test-IsStarLine -Line $stars)) {
        throw "Expected a star line after $name at line $($index + 1), got '$stars'."
    }

    $index++

    $description = Get-RequiredLine -Lines $lines -Index $index -Label "description for $name"
    $index++

    $language = ''
    $tags = New-Object System.Collections.Generic.List[string]

    if ($index -lt $lines.Count) {
        $nextLine = $lines[$index]

        if (-not (Test-IsRepoName -Line $nextLine) -and (Test-LooksLikeLanguage -Line $nextLine)) {
            $language = $nextLine
            $index++
        }
    }

    while ($index -lt $lines.Count) {
        $nextLine = $lines[$index]

        if (Test-IsRepoName -Line $nextLine) {
            break
        }

        $tags.Add($nextLine)
        $index++
    }

    $entries.Add([pscustomobject]@{
            Name        = $name
            Stars       = $stars
            Description = $description
            Language    = $language
            Tags        = @($tags)
            TagsText    = ($tags -join '; ')
        })
}

if ($entries.Count -eq 0) {
    throw 'No repository entries were parsed from the input file.'
}

$markdownLines = New-Object System.Collections.Generic.List[string]
$markdownLines.Add("# $OutputHeading")
$markdownLines.Add('')

foreach ($entry in $entries) {
    $markdownLines.Add("Name: $($entry.Name)")
    $markdownLines.Add("Stars: $($entry.Stars)")
    $markdownLines.Add("Description: $($entry.Description)")
    $markdownLines.Add("Language: $($entry.Language)")

    if ($entry.Tags.Count -eq 1) {
        $markdownLines.Add("Tag: $($entry.Tags[0])")
    }
    else {
        $markdownLines.Add("Tags: $($entry.TagsText)")
    }

    $markdownLines.Add('')
}

if ($markdownLines.Count -gt 0 -and [string]::IsNullOrWhiteSpace($markdownLines[$markdownLines.Count - 1])) {
    $markdownLines.RemoveAt($markdownLines.Count - 1)
}

$csvRows = foreach ($entry in $entries) {
    [pscustomobject]@{
        Name        = $entry.Name
        Stars       = $entry.Stars
        Description = $entry.Description
        Language    = $entry.Language
        Tags        = $entry.TagsText
    }
}

Set-Content -Path $MarkdownOutputPath -Value $markdownLines -Encoding utf8
$csvRows | Export-Csv -Path $CsvOutputPath -NoTypeInformation -Encoding utf8

Write-Host "Parsed $($entries.Count) repositories from $resolvedInputPath"
Write-Host "Wrote markdown output to $((Resolve-Path -LiteralPath $MarkdownOutputPath).Path)"
Write-Host "Wrote CSV output to $((Resolve-Path -LiteralPath $CsvOutputPath).Path)"