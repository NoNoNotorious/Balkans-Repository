# Find-AIProjects.ps1
# Discovers AI-spawned projects on your Windows machine

param(
    [string]$OutputPath = "$env:USERPROFILE\Documents\AI-Projects-Report.md",
    [switch]$UseEverything
)

$report = @()
$report += "# AI Projects Discovery Report"
$report += "Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
$report += ""

# Common locations to search
$searchPaths = @(
    "$env:USERPROFILE\Documents",
    "$env:USERPROFILE\Desktop",
    "$env:USERPROFILE\source",
    "$env:USERPROFILE\projects",
    "$env:USERPROFILE\code",
    "$env:USERPROFILE\dev",
    "$env:USERPROFILE\.claude",
    "$env:USERPROFILE\.codex",
    "$env:USERPROFILE\OneDrive\Documents"
)

# AI project indicators
$aiIndicators = @(
    "CLAUDE.md",
    "claude.json",
    ".claude",
    ".codex",
    "cursor.json",
    ".cursor",
    "copilot",
    ".github\copilot",
    "aider.conf",
    ".aider"
)

Write-Host "Scanning for AI projects..." -ForegroundColor Cyan

# Method 1: Using Everything CLI (faster)
if ($UseEverything) {
    $esPath = "C:\Program Files\Everything\es.exe"
    if (-not (Test-Path $esPath)) {
        $esPath = "C:\Program Files (x86)\Everything\es.exe"
    }

    if (Test-Path $esPath) {
        $report += "## Projects Found via Everything"
        $report += ""

        foreach ($indicator in $aiIndicators) {
            Write-Host "  Searching for $indicator..." -ForegroundColor Gray
            $results = & $esPath $indicator 2>$null
            if ($results) {
                $report += "### $indicator"
                foreach ($result in $results) {
                    $parentFolder = Split-Path $result -Parent
                    $report += "- ``$parentFolder``"
                }
                $report += ""
            }
        }
    } else {
        Write-Host "Everything CLI (es.exe) not found. Install from voidtools.com or run without -UseEverything" -ForegroundColor Yellow
    }
}

# Method 2: Traditional search
$report += "## Projects by Location"
$report += ""

$foundProjects = @{}

foreach ($path in $searchPaths) {
    if (Test-Path $path) {
        Write-Host "  Scanning $path..." -ForegroundColor Gray

        # Find git repos (likely projects)
        $gitFolders = Get-ChildItem -Path $path -Directory -Recurse -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -eq ".git" } |
            Select-Object -ExpandProperty Parent -First 50

        foreach ($folder in $gitFolders) {
            $projectPath = $folder.FullName
            $projectName = $folder.Name

            # Check for AI indicators
            $aiTool = "Unknown"
            if (Test-Path "$projectPath\CLAUDE.md") { $aiTool = "Claude" }
            elseif (Test-Path "$projectPath\.claude") { $aiTool = "Claude" }
            elseif (Test-Path "$projectPath\.codex") { $aiTool = "Codex" }
            elseif (Test-Path "$projectPath\.cursor") { $aiTool = "Cursor" }
            elseif (Test-Path "$projectPath\.aider*") { $aiTool = "Aider" }
            elseif (Test-Path "$projectPath\.github\copilot*") { $aiTool = "Copilot" }

            $key = $projectPath
            if (-not $foundProjects.ContainsKey($key)) {
                $foundProjects[$key] = @{
                    Name = $projectName
                    Path = $projectPath
                    AI = $aiTool
                    HasPackageJson = Test-Path "$projectPath\package.json"
                    HasReadme = Test-Path "$projectPath\README.md"
                }
            }
        }
    }
}

# Group by AI tool
$grouped = $foundProjects.Values | Group-Object -Property AI

foreach ($group in $grouped) {
    $report += "### $($group.Name) Projects"
    foreach ($project in $group.Group) {
        $extras = @()
        if ($project.HasPackageJson) { $extras += "npm" }
        if ($project.HasReadme) { $extras += "README" }
        $extraStr = if ($extras) { " [" + ($extras -join ", ") + "]" } else { "" }
        $report += "- **$($project.Name)**$extraStr"
        $report += "  - Path: ``$($project.Path)``"
    }
    $report += ""
}

# Claude Code sessions
$report += "## Claude Code Session History"
$claudePath = "$env:USERPROFILE\.claude"
if (Test-Path $claudePath) {
    $report += "Found Claude config at: ``$claudePath``"
    $projects = Get-ChildItem "$claudePath\projects" -Directory -ErrorAction SilentlyContinue
    if ($projects) {
        foreach ($p in $projects) {
            $report += "- $($p.Name)"
        }
    }
} else {
    $report += "No Claude config found at ``$claudePath``"
}
$report += ""

# Summary
$report += "## Summary"
$report += "- Total projects found: $($foundProjects.Count)"
$report += "- Search completed: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"

# Output
$reportText = $report -join "`n"
$reportText | Out-File -FilePath $OutputPath -Encoding UTF8

Write-Host ""
Write-Host "Report saved to: $OutputPath" -ForegroundColor Green
Write-Host "Found $($foundProjects.Count) projects" -ForegroundColor Cyan

# Also display in console
Write-Host ""
Write-Host $reportText
