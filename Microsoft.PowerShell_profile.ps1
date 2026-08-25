$githubUser = "DBB-MattB" # Change this here if you forked the repository.
$name = "Matt" # Change this to your name.
$githubRepo = "unix-ps5" # Change this here if you forked the repository and changed the name.
$githubBaseURL = "https://raw.githubusercontent.com/$githubUser/$githubRepo/main"
$OhMyPoshConfigFileName = "montys.omp.json" # Filename of the OhMyPosh config file
$OhMyPoshConfig = "https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes/$OhMyPoshConfigFileName" # URL of the OhMyPosh config file, make sure to use the last part of the raw link, (stands for the filename) in the variable on the line below

# -----------------------------------------------------------------------------

# Windows PowerShell 5.1 defaults to TLS 1.0/1.1, which GitHub (and most CDNs) no longer accept.
# Without this, every Invoke-WebRequest/Invoke-RestMethod call below would fail.
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

if ($PSVersionTable.PSVersion -lt [version]'5.1') {
    Write-Warning "unix-ps5 is designed for Windows PowerShell 5.1 or later. Detected: $($PSVersionTable.PSVersion). Some features may not work."
}

# Check internet access
# Use CIM as there is no timeout on Test-Connection in PowerShell 5.1 and it is generally slow.
$timeout = 1000
$pingResult = Get-CimInstance -ClassName Win32_PingStatus -Filter "Address = 'github.com' AND Timeout = $timeout" -Property StatusCode 2>$null
if ($pingResult.StatusCode -eq 0) {
    $global:canConnectToGitHub = $true
} else {
    $global:canConnectToGitHub = $false
}

# Define vars.
$baseDir = "$HOME\unix-ps5"
$configPath = "$baseDir\pwsh_custom_config.yml"
$xConfigPath = "$baseDir\pwsh_full_custom_config.yml" # This file exists if the prompt is fully installed with all dependencies.
$promptColor = "DarkCyan" # Choose a colour in which the hello text is colored; All Colours: Black, Blue, Cyan, DarkBlue, DarkCyan, DarkGray, DarkGreen, DarkMagenta, DarkRed, DarkYellow, Grey, Green, Magenta, Red, White, Yellow.
$font = "FiraCode" # Font-Display and variable Name, name the same as font_folder
$font_url = "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.2.1/FiraCode.zip" # Put here the URL of the font file that should be installed
$fontFileName = "FiraCodeNerdFontMono-Regular.ttf" # Put here the font file that should be installed
$font_folder = "FiraCode" # Put here the name of the zip folder of the downloaded font, but without the .zip extension.

$modules = @(
    # This is a list of modules that need to be imported/installed
    @{ Name = "Powershell-Yaml"; ConfigKey = "Powershell-Yaml_installed" },
    @{ Name = "Terminal-Icons"; ConfigKey = "Terminal-Icons_installed" },
    @{ Name = "PoshFunctions"; ConfigKey = "PoshFunctions_installed" }
)
$files = @("Microsoft.PowerShell_profile.ps1", "installer.ps1", "pwsh_helper.ps1", "functions.ps1", $OhMyPoshConfigFileName)

# Message to tell the user what to do after installation
$infoMessage = @"
To fully utilise the custom unix-ps5 profile, please follow these steps:
1. Set Windows Terminal as the default terminal (recommended for correct colours and Nerd Font glyphs).
2. Choose Windows PowerShell as the preferred startup profile in Windows Terminal.
3. Go to Settings > Defaults > Appearance > Font and select the Nerd Font.

These steps are necessary to ensure the profile works as intended.
If you have further questions on how to set the above, don't hesitate to ask me by filing an issue on my repository after you have tried searching the web for yourself.
"@

$scriptBlock = {
    param($githubUser, $files, $baseDir, $canConnectToGitHub, $githubBaseURL)
    # Start-Job spawns a separate powershell.exe process, so TLS 1.2 must be enforced here again.
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $helperText = (Invoke-WebRequest -Uri "$githubBaseURL/pwsh_helper.ps1" -UseBasicParsing).Content
    # Strip the UTF-8 BOM before iex (see Get-ScriptText).
    if ($null -ne $helperText) { $helperText = $helperText.TrimStart([char]0xFEFF) }
    Invoke-Expression $helperText
    BackgroundTasks
}

# -----------------------------------------------------------------------------
# Functions
# -----------------------------------------------------------------------------

# Downloads a script and returns its text, stripped of a leading UTF-8 BOM.
# The BOM is required on disk for the PS 5.1 file parser, but when the content is
# invoked as a string via Invoke-Expression the BOM becomes part of the first
# token and breaks the first statement (e.g. '﻿$githubUser' is not recognized).
function Get-ScriptText {
    param([string]$Url)
    $content = (Invoke-WebRequest -Uri $Url -UseBasicParsing).Content
    if ($null -ne $content) { return $content.TrimStart([char]0xFEFF) }
    return $content
}

# Simple built-in prompt (current path + git branch) used whenever Oh My Posh
# is unavailable, fails to initialise, or the host is the PowerShell ISE.
function Set-FallbackPrompt {
    function global:prompt {
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object Security.Principal.WindowsPrincipal($identity)
        $adminPrefix = ''
        if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
            $adminPrefix = '[ADMIN] '
        }

        $currentPath = $executionContext.SessionState.Path.CurrentLocation.Path

        # Walk up the directory tree looking for a .git folder (or .git file for worktrees)
        $branch = ''
        $dir = New-Object System.IO.DirectoryInfo($currentPath)
        while ($null -ne $dir) {
            $gitPath = Join-Path -Path $dir.FullName -ChildPath '.git'
            if (Test-Path $gitPath) {
                $headFile = Join-Path -Path $gitPath -ChildPath 'HEAD'
                if (-not (Get-Item $gitPath -Force).PSIsContainer) {
                    # Worktree: .git is a file containing "gitdir: <path>"
                    $gitDirContent = Get-Content $gitPath -ErrorAction SilentlyContinue
                    if ($gitDirContent -match 'gitdir:\s*(.+)') {
                        $headFile = Join-Path -Path $Matches[1].Trim() -ChildPath 'HEAD'
                    }
                }
                $head = Get-Content $headFile -ErrorAction SilentlyContinue
                if ($head -match 'ref: refs/heads/(.+)') {
                    $branch = " [$($Matches[1])]"
                }
                break
            }
            $dir = $dir.Parent
        }

        Write-Host "$adminPrefix$currentPath" -NoNewline -ForegroundColor Cyan
        if ($branch) {
            Write-Host $branch -NoNewline -ForegroundColor Magenta
        }
        "`nPS $('>' * ($nestedPromptLevel + 1)) "
    }
}

# ----------------------------------------------------------------------------

Write-Host ""
Write-Host "Welcome $name ⚡" -ForegroundColor $promptColor
Write-Host ""

# Function to check if all the $files exist or not.
$allFilesExist = $files | ForEach-Object { Join-Path -Path $baseDir -ChildPath $_ } | Test-Path -PathType Leaf -ErrorAction SilentlyContinue | ForEach-Object { $_ -eq $true }
if ($allFilesExist -contains $false) {
    $injectionMethod = "remote"
} else {
    $injectionMethod = "local"
    $OhMyPoshConfig = Join-Path -Path $baseDir -ChildPath $OhMyPoshConfigFileName
}

# Check for dependencies and if not, chainload the installer.
if (Test-Path -Path $xConfigPath) {
    # Check if the Master config file exists; if so, skip every other check.
    Write-Host "✅ Successfully initialized unix-ps5`n" -ForegroundColor Green
    Import-Module Terminal-Icons -ErrorAction SilentlyContinue
} else {
    # If there is no internet connection, we cannot install anything.
    if (-not $global:canConnectToGitHub) {
        Write-Host "❌ Skipping initialisation due to GitHub not responding within 1 second." -ForegroundColor Red
        # 'return' instead of 'exit' so we never close the user's console window.
        return
    }
    . Invoke-Expression (Get-ScriptText "$githubBaseURL/installer.ps1")
    Install-NuGet
    if (-not (Test-PowerShellVersion)) { return }
    Test-CreateProfile
    Install-Config
}

# Inject Oh My Posh.
# Oh My Posh runs on Windows PowerShell 5.1 but is only officially supported on PS 7+,
# so guard it and fall back to a plain built-in prompt if anything goes wrong.
# The ISE cannot render ANSI escape sequences, so it always gets the fallback prompt.
$isISE = ($host.Name -eq 'Windows PowerShell ISE Host')
if ($isISE) {
    Set-FallbackPrompt
} elseif (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    try {
        oh-my-posh init pwsh --config $OhMyPoshConfig | Invoke-Expression
    } catch {
        Write-Host "⚠️ Oh My Posh failed to initialise ($($_.Exception.Message)). Using fallback prompt." -ForegroundColor Yellow
        Set-FallbackPrompt
    }
} else {
    Set-FallbackPrompt
}

# ----------------------------------------------------------
# Load functions + background tasks
# Note: the deferred-loading runspace trick from unix-pwsh relies on
# PowerShell 7 internals and was removed for this 5.1 port.
# ----------------------------------------------------------

if ($injectionMethod -eq "local") {
    . "$baseDir\functions.ps1"
    # Execute the background tasks
    Start-Job -ScriptBlock $scriptBlock -ArgumentList $githubUser, $files, $baseDir, $global:canConnectToGitHub, $githubBaseURL | Out-Null
} else {
    if ($global:canConnectToGitHub) {
        # Load Functions
        . Invoke-Expression (Get-ScriptText "$githubBaseURL/functions.ps1")
        # Update the local cache of files in the background
        Start-Job -ScriptBlock $scriptBlock -ArgumentList $githubUser, $files, $baseDir, $global:canConnectToGitHub, $githubBaseURL | Out-Null
    } else {
        Write-Host "❌ Skipping initialisation due to GitHub not responding within 1 second." -ForegroundColor Red
    }
}
