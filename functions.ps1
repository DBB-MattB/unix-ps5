# Functions to mimic some of the functionality of the Unix shell

# Ensure TLS 1.2 so web-based functions (e.g. Get-PubIP) also work when this
# file is loaded standalone under Windows PowerShell 5.1.
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Does the the rough equivalent of dir /s /b. For example, dirs *.png is dir /s /b *.png
function dirs {
    if ($args.Count -gt 0) {
        Get-ChildItem -Recurse -Include "$args" | Foreach-Object FullName
    } else {
        Get-ChildItem -Recurse | Foreach-Object FullName
    }
}

function sed($file, $find, $replace) {
    # -Raw reads the file as a single string so multi-line content is handled correctly;
    # -NoNewline keeps Set-Content from appending an extra trailing newline.
    (Get-Content $file -Raw).Replace("$find", $replace) | Set-Content $file -NoNewline
}

function which($name) {
    Get-Command $name | Select-Object -ExpandProperty Definition
}

function export($name, $value) {
    set-item -force -path "env:$name" -value $value;
}

function pgrep($name) {
    Get-Process $name
}

function grep {
    param (
        [string]$regex,
        [string]$dir
    )
    process {
        if ($dir) {
            # SilentlyContinue skips files/folders we cannot read instead of flooding the console.
            Get-ChildItem -Path $dir -Recurse -File -ErrorAction SilentlyContinue | Select-String -Pattern $regex
        } else {     # Use if piped input is provided
            $input | Select-String -Pattern $regex
        }
    }
}

function pkill {
    param (
        [string]$name
    )
    process {
        if ($name) {
            Get-Process $name -ErrorAction SilentlyContinue | Stop-Process
        } else {
            $input | ForEach-Object { Get-Process $_ -ErrorAction SilentlyContinue | Stop-Process }
        }
    }
}

function head {
    param (
        [string]$Path,
        [int]$n = 10
    )
    process {
        if ($Path) {
            Get-Content $Path -Head $n
        } else {
            $input | Select-Object -First $n
        }
    }
}

function tail {
    param (
        [string]$Path,
        [int]$n = 10
    )
    process {
        if ($Path) {
            Get-Content $Path -Tail $n
        } else {
            $input | Select-Object -Last $n
        }
    }
}

# Unzip function
function unzip {
    param (
        [string]$file
    )
    process {
        if ($file) {
            $fullPath = Join-Path -Path $pwd -ChildPath $file
            if (Test-Path $fullPath) {
                Write-Output "Extracting $file to $pwd"
                Expand-Archive -Path $fullPath -DestinationPath $pwd
            } else {
                Write-Output "File $file does not exist in the current directory"
            }
        } else {
            $input | ForEach-Object {
                $fullPath = Join-Path -Path $pwd -ChildPath $_
                if (Test-Path $fullPath) {
                    Write-Output "Extracting $_ to $pwd"
                    Expand-Archive -Path $fullPath -DestinationPath $pwd
                } else {
                    Write-Output "File $_ does not exist in the current directory"
                }
            }
        }
    }
}

function du {
    param (
        [string]$Path = (Get-Location)
    )
    try {
        # Get all items recursively at the specified path.
        $items = Get-ChildItem -Path $Path -Recurse -ErrorAction SilentlyContinue
        # Separate files and directories
        $files = $items | Where-Object { -not $_.PSIsContainer }
        $directories = $items | Where-Object { $_.PSIsContainer }
        # Measure properties
        $fileCount = $files.Count
        $directoryCount = $directories.Count
        $totalBytes = ($files | Measure-Object -Property Length -Sum).Sum
        # Convert bytes to a human-readable format
        if ($totalBytes -ge 1TB) {
            $size = "{0:N2} TB" -f ($totalBytes / 1TB)
        } elseif ($totalBytes -ge 1GB) {
            $size = "{0:N2} GB" -f ($totalBytes / 1GB)
        } elseif ($totalBytes -ge 1MB) {
            $size = "{0:N2} MB" -f ($totalBytes / 1MB)
        } elseif ($totalBytes -ge 1KB) {
            $size = "{0:N2} KB" -f ($totalBytes / 1KB)
        } else {
            $size = "{0:N2} bytes" -f $totalBytes
        }
        # Output results
        Write-Output "Directory Count : $directoryCount"
        Write-Output "File Count      : $fileCount"
        Write-Output "Total Size      : $size"
    } catch {
        Write-Output "An error occurred: $_"
    }
}

# Short ulities
function ll { Get-ChildItem -Path $pwd -File }
function df { Get-Volume }

# Aliases for reboot and poweroff
function Reboot-System { Restart-Computer -Force }
Set-Alias reboot Reboot-System
function Poweroff-System { Stop-Computer -Force }
Set-Alias poweroff Poweroff-System

# Useful file-management functions
function cd... { Set-Location ..\.. }
function cd.... { Set-Location ..\..\.. }

# Hash functions
function md5 {
    param (
        [string]$Path
    )
    process {
        if ($Path) {
            Get-FileHash -Algorithm MD5 $Path
        } else {
            $input | ForEach-Object { Get-FileHash -Algorithm MD5 $_ }
        }
    }
}

function sha1 {
    param (
        [string]$Path
    )
    process {
        if ($Path) {
            Get-FileHash -Algorithm SHA1 $Path
        } else {
            $input | ForEach-Object { Get-FileHash -Algorithm SHA1 $_ }
        }
    }
}

function sha256 {
    param (
        [string]$Path
    )
    process {
        if ($Path) {
            Get-FileHash -Algorithm SHA256 $Path
        } else {
            $input | ForEach-Object { Get-FileHash -Algorithm SHA256 $_ }
        }
    }
}

# Display system uptime
function uptime {
    # Get-CimInstance is available since PowerShell 3, so no WMI fallback is needed.
    $lastBootUpTime = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime
    $uptime = (Get-Date) - $lastBootUpTime
    "Online since $($uptime.Days) days, $($uptime.Hours) hours, $($uptime.Minutes) minutes"
}

function ssh-copy-key {
    param(
        [parameter(Position=0)]
        [string]$user,

        [parameter(Position=1)]
        [string]$ip
    )
    $pubKeyPath = "~\.ssh\id_ed25519.pub"
    $sshCommand = "cat $pubKeyPath | ssh $user@$ip 'cat >> ~/.ssh/authorized_keys'"
    Invoke-Expression $sshCommand
}

function top {
    if ($host -and $host.UI.SupportsVirtualTerminal) {
        Clear-Host
        $lines = $Host.UI.RawUI.WindowSize.Height
        $cols = $Host.UI.RawUI.WindowSize.Width
        [int]$min = 10
        $topCount = ($lines - $min)
        if ($lines -le $min) {
            $topCount = $lines
        }
        $sortDesc = 'CPU'
        $pp = $ProgressPreference
        $ProgressPreference = "SilentlyContinue"
        # Get-ComputerInfo takes several seconds, so collect the static OS info
        # once up-front and refresh only the volatile values inside the loop.
        $info = Get-ComputerInfo
        try {
            while (1) {
                $os = Get-CimInstance -ClassName Win32_OperatingSystem
                $pInuse = $os.TotalVisibleMemorySize - $os.FreePhysicalMemory
                $phys = [math]::round(($os.TotalVisibleMemorySize/1MB),2)
                $physuse = ($pInuse/$os.TotalVisibleMemorySize).toString("P")
                $cpuAv = (Get-CimInstance -ClassName win32_processor | Measure-Object -Property LoadPercentage -Average).Average
                $up = (Get-Date) - $os.LastBootUpTime
                $processes = Get-Process
                write-host "system: $($info.CsCaption) uptime: $($up.Days)d $($up.Hours)h $($up.Minutes)m OS version $($info.OsVersion) $($info.OSDisplayVersion)"
                write-host "process: $($processes.Count) users: $($info.OsNumberOfUsers) Sort: $($sortDesc.PadRight(7))"
                write-host "cpus: $($info.CsNumberOfLogicalProcessors) load: $($cpuAv)% Physical memory: $phys usage: $physUse"
                $processes | Sort-Object -desc $sortDesc | Select-Object -first $topCount | format-table
                # if ($host.UI.RawUI.KeyAvailable) # doesn't work?
                if ([Console]::KeyAvailable)
                {
                    $key = $host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
                    switch ($key.character) {
                        'c'{
                            $sortDesc = 'CPU'
                        }
                        'h' {
                            $sortDesc = 'Handles'
                        }
                        'n'{
                            $sortDesc = 'NPM'
                        }
                        'p' {
                            $sortDesc = 'PM'
                        }
                        'q'{
                            Clear-Host
                            return
                        }
                        'w'{
                            $sortDesc = 'WS'
                        }
                    }
                }
                else {
                    Start-Sleep 0.5
                }
                if (($Host.UI.RawUI.WindowSize.Height -ne $lines) -or
                ($Host.UI.RawUI.WindowSize.Width -ne $cols)) {
                    Clear-Host
                    $lines = $Host.UI.RawUI.WindowSize.Height
                    $cols = $Host.UI.RawUI.WindowSize.Width
                    $topCount = ($lines - $min)
                    if ($lines -le $min) {
                        $topCount = $lines
                    }
                }
                $host.UI.RawUI.CursorPosition = @{x = 0; y = 0}
            }
        }
        finally {
            $ProgressPreference = $pp
        }
    }
}

function touch {
    param (
        [Parameter(Mandatory = $true, ValueFromRemainingArguments = $true)]
        [string[]]$files
    )

    foreach ($file in $files) {
        if (Test-Path $file) {
            (Get-Item $file).LastWriteTime = Get-Date
        } else {
            New-Item -ItemType File -Path $file | Out-Null
        }
    }
}

# Network utilities
function Get-PubIP {
    (Invoke-RestMethod -Uri 'https://api.ipify.org').Trim()
}

function Get-PrivIP {
    Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.InterfaceAlias -notmatch 'Loopback' -and $_.IPAddress -notlike '169.254.*' } |
        Select-Object InterfaceAlias, IPAddress, PrefixLength
}

# Lazy-git: pull, stage everything, commit with the given message and push
function gitpush {
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromRemainingArguments = $true)]
        [string[]]$Message
    )
    git pull
    git add -A
    git commit -m ($Message -join ' ')
    git push
}

# Explorer helpers
function expl { explorer.exe . }

function explrestart {
    Stop-Process -Name explorer -Force
    Start-Sleep -Seconds 1
    # Explorer normally restarts itself; start it manually if it did not.
    if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) {
        Start-Process explorer.exe
    }
}
