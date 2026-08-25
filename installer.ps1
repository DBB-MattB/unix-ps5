function Test-ExecPolicy {
    $execPolicy = Get-ExecutionPolicy
    if ($execPolicy -ne "RemoteSigned") {
        Write-Host "Execution Policy is not set to RemoteSigned. This can lead to errors, when trying to install this shell." -ForegroundColor Yellow
        $answer = Read-Host "Would you like to set the Execution Policy to RemoteSigned? (Y/N)"
        if ($answer -match '^[Yy]') {
            Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
        }
    }
}


function Install-NuGet {
    # PSGallery requires TLS 1.2; Windows PowerShell 5.1 defaults to TLS 1.0/1.1.
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    # Install NuGet to ensure the other packages can be installed.
    $nugetProvider = Get-PackageProvider -Name NuGet -ErrorAction SilentlyContinue
    if (-not $nugetProvider) {
        Write-Host "NuGet provider not found. Installing..."
        Install-PackageProvider -Name NuGet -Force -Scope CurrentUser
        Import-PackageProvider -Name NuGet -Force
        Write-Host "NuGet provider installed."
    } else {
        Write-Host "NuGet provider is already installed."
    }
    # Trust the PSGallery repository for while installing this powershell profile.
    Set-PSRepository -Name "PSGallery" -InstallationPolicy Trusted
}


function Test-PowerShellVersion {
    if ($PSVersionTable.PSVersion -lt [version]'5.1') {
        Write-Host "❌ unix-ps5 requires Windows PowerShell 5.1 or later. Detected: $($PSVersionTable.PSVersion)" -ForegroundColor Red
        Write-Host "Please install the Windows Management Framework 5.1: https://aka.ms/wmf51" -ForegroundColor Yellow
        return $false
    }
    Write-Host "✅ Windows PowerShell $($PSVersionTable.PSVersion) detected." -ForegroundColor Green
    return $true
}


function Test-CreateProfile {
    $profilePath = $PROFILE
    $profileDir = Split-Path -Path $profilePath -Parent
    $githubProfileUrl = "$githubBaseURL/Microsoft.PowerShell_profile.ps1"
    $blockVersion = "1.0.1" # Change this to the current version of the block

    # Create $PATH folder if not exists
    if (-not (Test-Path -Path $profileDir)) {
        New-Item -ItemType Directory -Path $profileDir -Force | Out-Null
    }

    # Create profile if not exists
    if (-not (Test-Path -Path $profilePath)) {
        New-Item -ItemType File -Path $profilePath | Out-Null
    }

    # Define the profile block with versioning
    $profileBlock = @"
# BEGIN unix-ps5 v$blockVersion
if (Test-Path (Join-Path -Path `$env:USERPROFILE -ChildPath "unix-ps5\Microsoft.PowerShell_profile.ps1")) {
    . (Join-Path -Path `$env:USERPROFILE -ChildPath "unix-ps5\Microsoft.PowerShell_profile.ps1")
} else {
    iex ((iwr "$githubProfileUrl" -UseBasicParsing).Content.TrimStart([char]0xFEFF))
}
# END unix-ps5 v$blockVersion
"@

    # Read current profile content
    $currentContent = Get-Content -Path $profilePath -Raw

    # Remove any standalone occurrences of the block content (match without the surrounding BEGIN/END markers)
    $currentContent = $currentContent -replace '(?m)^\s*if\s*\(\s*Test-Path\s*\(\s*Join-Path\s*-Path\s*`?\$env:USERPROFILE\s*-ChildPath\s*"unix-ps5\\Microsoft.PowerShell_profile\.ps1"\s*\)\s*\)\s*\{\s*\.?\s*\(\s*Join-Path\s*-Path\s*`?\$env:USERPROFILE\s*-ChildPath\s*"unix-ps5\\Microsoft.PowerShell_profile\.ps1"\s*\)\s*\}\s*else\s*\{\s*iex\s*\(\s*iwr\s*".*?/Microsoft\.PowerShell_profile\.ps1"(\s+-UseBasicParsing)?\s*\)\.Content\s*\}\s*$', ''

    # Clean up BOM-corrupted line fragments written by an earlier broken run.
    # When the BOM was included in an iex'd string, the comment '# This script also runs
    # inside background jobs (separate powershell.exe processes)' was not parsed as a
    # comment, so the word 'separate' was executed and the line ended up in the profile.
    $currentContent = $currentContent -replace '(?m)^.*runs inside background jobs.*\r?\n?', ''
    # Check for existing block and its version
    if ($currentContent -match "# BEGIN unix-ps5 v(\d+\.\d+\.\d+)") {
        $existingVersion = $matches[1]
        if ($existingVersion -eq $blockVersion) {
            Write-Host "'unix-ps5' block version $blockVersion is already up-to-date at $profilePath." -ForegroundColor Green
            return
        } else {
            # Remove the old block
            $currentContent = $currentContent -replace "# BEGIN unix-ps5 v$existingVersion.*?# END unix-ps5 v$existingVersion", ""
        }
    }

    # Append the updated profile block with start and end tags and version
    $currentContent | Set-Content -Path $profilePath
    Add-Content -Path $profilePath -Value $profileBlock
    Write-Host "PowerShell profile updated with 'unix-ps5' block version $blockVersion at $profilePath." -ForegroundColor Yellow
}


function Initialize-DevEnv {
    # Load the helper once so Test-CommandExists, Test-ohmyposh, Test-$font etc. are all available.
    if ($global:canConnectToGitHub) {
        . Invoke-Expression (Get-ScriptText "$githubBaseURL/pwsh_helper.ps1")
    }

    $importedModuleCount = 0
    foreach ($module in $modules) {
        $isInstalled = Get-ConfigValue -Key $module.ConfigKey
        if ($isInstalled -ne "True") {
            Write-Host "Initializing $($module.Name) module..."
            Initialize-Module $module.Name
        } else {
            Import-Module $module.Name
            $importedModuleCount++
        }
    }
    if ($importedModuleCount -eq @($modules).Count) {
        New-Item -ItemType File -Path $xConfigPath | Out-Null
    }
    Write-Host "✅ Imported $importedModuleCount modules successfully." -ForegroundColor Green
    if ($ohmyposh_installed -ne "True") {
        Test-ohmyposh
    }
    $font_installed_var = "${font}_installed"
    if (((Get-Variable -Name $font_installed_var -ErrorAction SilentlyContinue).Value) -ne "True") {
        & "Test-$font"
    }
    Test-sudo
    Write-Host "✅ Successfully initialized unix-ps5 with all modules and applications`n" -ForegroundColor Green
    if (Test-CommandExists wt.exe) {
        wt.exe -p "Windows PowerShell"
    }
    $null = Show-MessageBox $infoMessage 'Important Notice' -Buttons OK -Icon Information
    # Remove the trust from PSGallery Repository
    Set-PSRepository -Name "PSGallery" -InstallationPolicy Untrusted
    Write-Host "Please restart your PowerShell session to apply all changes." -ForegroundColor Green
}


# Function to create config file
function Install-Config {
    if (-not (Test-Path -Path $configPath)) {
        # First we need to make sure the folder for the config file exists.
        $configDirectory = Split-Path -Path $configPath
        if (-not (Test-Path -Path $configDirectory)) {
            New-Item -ItemType Directory -Path $configDirectory -Force | Out-Null
        }
        # Now create the actual config file
        New-Item -ItemType File -Path $configPath | Out-Null
        Write-Host "Configuration file created at $configPath" -ForegroundColor Yellow
    } else {
        Write-Host "✅ Successfully loaded config file" -ForegroundColor Green
    }
    Initialize-Keys
    Initialize-DevEnv
}


# Function to set a value in the config file
function Set-ConfigValue {
    param (
        [string]$Key,
        [string]$Value
    )
    $config = @{}
    # Try to load the existing config file content
    if (Test-Path -Path $configPath) {
        $content = Get-Content $configPath -Raw
        if (-not [string]::IsNullOrEmpty($content)) {
            $config = $content | ConvertFrom-Yaml
        }
    }
    # Ensure $config is a hashtable
    if (-not $config) {
        $config = @{}
    }
    $config[$Key] = $Value
    $config | ConvertTo-Yaml | Set-Content $configPath
    Initialize-Keys
}


# Function to get a value from the config file
function Get-ConfigValue {
    param (
        [string]$Key
    )
    $config = @{}
    # Try to load the existing config file content
    if (Test-Path -Path $configPath) {
        $content = Get-Content $configPath -Raw
        if (-not [string]::IsNullOrEmpty($content)) {
            $config = $content | ConvertFrom-Yaml
        }
    }
    # Ensure $config is a hashtable
    if (-not $config) {
        $config = @{}
    }
    return $config[$Key]
}


function Initialize-Module {
    param (
        [string]$moduleName
    )
    # Check if the module is already installed
    $moduleInstalled = Get-Module -ListAvailable -Name $moduleName

    if ($null -eq $moduleInstalled) {
        # Proceed only if the module is not installed
        if ($global:canConnectToGitHub) {
            try {
                Install-Module -Name $moduleName -Scope CurrentUser -SkipPublisherCheck
                Set-ConfigValue -Key "${moduleName}_installed" -Value "True"
            } catch {
                Write-Error "❌ Failed to install module ${moduleName}: $_"
            }
        } else {
            Write-Host "❌ Skipping Module initialization check due to GitHub.com not responding within 1 second." -ForegroundColor Yellow
        }
    } else {
        # If the module is already installed, set the config value and import it
        Set-ConfigValue -Key "${moduleName}_installed" -Value "True"
        Import-Module -Name $moduleName
        Write-Host "✅ Module $moduleName is already installed. Importing..."
    }
}


function Initialize-Keys {
    $keys = "Terminal-Icons_installed", "Powershell-Yaml_installed", "PoshFunctions_installed", "${font}_installed", "vscode_installed", "ohmyposh_installed"
    foreach ($key in $keys) {
        $value = Get-ConfigValue -Key $key
        Set-Variable -Name $key -Value $value -Scope Global
    }
}


function Test-sudo {
    if (Test-CommandExists sudo) {
        Write-Host "✅ sudo is installed." -ForegroundColor Green
    } else {
        if (-not (Test-CommandExists winget)) {
            Write-Host "winget is not available on this machine, skipping Gsudo installation." -ForegroundColor Yellow
            return
        }
        Write-Host "No sudo currently installed, would you like to install Gsudo by GerardoG (https://github.com/gerardog/gsudo)?" -ForegroundColor Yellow
        $installGsudo = Read-Host "Do you want to install Gsudo? (Y/N)"
        if ($installGsudo -eq 'Y' -or $installGsudo -eq 'y') {
            winget install gerardog.gsudo
            Write-Host "✅ Gsudo installed successfully." -ForegroundColor Green
        } else {
            Write-Host "❌ Gsudo installation skipped." -ForegroundColor Yellow
        }
    }
}
