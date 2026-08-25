# Contents
- [Contents](#contents)
- [Personal Windows PowerShell 5.1 Configuration 🖥️](#personal-windows-powershell-51-configuration-️)
  - [TL:DR](#tldr)
  - [Requirements 📋](#requirements-)
  - [Features 🌟](#features-)
  - [Showcase 🌟](#showcase-)
  - [Components Installed 🛠️](#components-installed-️)
  - [Configuration 📁](#configuration-)
  - [Usage 🚀](#usage-)
  - [Supported Linux Commands 🐧](#supported-linux-commands-)
  - [Differences from unix-pwsh (PowerShell 7) 🔄](#differences-from-unix-pwsh-powershell-7-)
  - [Contributing 🤝](#contributing-)
  - [Personalization 🎨](#personalization-)
  - [License 📜](#license-)


----

# Personal Windows PowerShell 5.1 Configuration 🖥️

Welcome! This is a port of [unix-pwsh](https://github.com/DBB-MattB/unix-pwsh) for **Windows PowerShell 5.1** (the version built into Windows 10/11 and Windows Server 2016+), for machines where PowerShell 7 cannot be installed. 🎉 It brings a touch of the Linux command-line experience to Windows systems. 🐧

Feel free to use, fork, and customise these scripts to enhance your own command-line experience. 🔧


## Disclaimer: ⚠️
Never directly inject any code from the World-Wide-Web into your devices, that you have not read through and verified its safe!
To make sure this can never happen to you, fork this repository and edit the file: `Microsoft.PowerShell_profile.ps1` and change the Variable `$githubUser` and `$name` to your GithubUsername and your real name for the Welcoming Message.


## TL:DR
- Paste this into your Windows PowerShell 5.1 console, make sure to change the username if you forked the repository:
```powershell
iex ((iwr "https://raw.githubusercontent.com/DBB-MattB/unix-ps5/main/Microsoft.PowerShell_profile.ps1" -UseBasicParsing).Content.TrimStart([char]0xFEFF))
```

## Requirements 📋
- **Windows PowerShell 5.1** (preinstalled on Windows 10/11 and Server 2016+; on older systems install [WMF 5.1](https://aka.ms/wmf51))
- **.NET Framework 4.7.2 or later** (preinstalled on current Windows 10/11)
- **Internet access on first run** (the installer pulls modules from PSGallery and caches all script files locally for offline use)
- Optional: **Windows Terminal** (for correct colours and Nerd Font glyphs), **winget** (for Oh My Posh / gsudo installs)

## Features 🌟
- **Bash-like Shell Experience**: Mimics Unix shell functionality, bringing familiarity to Windows PowerShell. 🐧
- **Oh My Posh Integration**: Enhances the user interface with stylish prompts and Git status indicators. ⚡ If Oh My Posh is not available (or you are in the ISE), a built-in fallback prompt with the current path and Git branch is used instead, so the shell always stays usable.
- **Automatic Installation**: The scripts automatically install necessary modules and components on first execution. 🛠️
- **Automatic Updates**: This project updates itself in the background; just make sure to merge changes if you forked my repository.
- **Local Cache**: Improved speed by using a local cache of all the files, which are frequently pulled from the internet, allowing full offline access.
- **Hardened for PowerShell 5.1**: Enforces TLS 1.2 (required by GitHub/PSGallery) and uses `-UseBasicParsing` on all web requests.

## Showcase 🌟
Here is an image of what the finished config looks like, but this can be easily changed via OhMyPosh.
However, this preview is not so meaningful, as most of the visual configuration is done by OhMyPosh.
![Showcase](./assets/showcase_pwsh.png)


## Components Installed 🛠️
- **Terminal-Icons Module**: Enhances terminal UI with icons. 🎨
- **Powershell-Yaml**: Facilitates configuration with a YAML file, saving time. 📝
- **PoshFunctions**: Essential functions for PowerShell. ⚙️
- **FiraCode Nerd Font**: Installs a stylish font for code readability. 🅰️
- **Oh My Posh**: Provides customizable prompt themes. 🎨 (Optional — a fallback prompt is used when it is not installed.)

Recommended but not auto-installed: **PSReadLine 2.x** (`Install-Module PSReadLine -Scope CurrentUser -Force`) greatly improves the command-line editing experience on Windows PowerShell 5.1 (better history, colouring and completion).

## Configuration 📁
- The configuration file is located at: `~/unix-ps5/pwsh_custom_config.yml`. This file stores all the configuration variables, facilitating faster loading by eliminating the need to check for installed elements every time.

- All configurable options, including module installation preferences and feature toggles, are centralised within this YAML file. This centralised approach streamlines the initialisation process, ensuring a quicker and more efficient startup experience. 🚀

## Usage 🚀
- To activate this configuration:
1. Paste in this command: `iex ((iwr "https://raw.githubusercontent.com/DBB-MattB/unix-ps5/main/Microsoft.PowerShell_profile.ps1" -UseBasicParsing).Content.TrimStart([char]0xFEFF))`.
2. The PowerShell profile is automatically created and the profile is injected into it if it does not exist. If it exists, manually place the snippet provided here into the $PROFILE by typing `notepad $PROFILE` into PowerShell. 🛠️:
> ```powershell
> if (Test-Path (Join-Path -Path $env:USERPROFILE -ChildPath "unix-ps5\Microsoft.PowerShell_profile.ps1")) { . (Join-Path -Path $env:USERPROFILE -ChildPath  "unix-ps5\Microsoft.PowerShell_profile.ps1") } else { iex ((iwr "https://raw.githubusercontent.com/DBB-MattB/unix-ps5/main/Microsoft.PowerShell_profile.ps1" -UseBasicParsing).Content.TrimStart([char]0xFEFF)) }
> ```

3. (Recommended) Use Windows Terminal with the **Windows PowerShell** profile and select the installed Nerd Font under Settings > Defaults > Appearance > Font. 🔄
4. Enjoy the enhanced PowerShell experience! 🎉

## Supported Linux Commands 🐧
The PowerShell profile includes aliases and functions that mimic common Linux commands, providing a familiar environment for users accustomed to Linux shell environments. Here are some of the supported Linux commands:

- `cd`: Changes the current directory. PowerShell equivalent: `Set-Location`.
- `ls`: Lists the contents of a directory. PowerShell equivalent: `Get-ChildItem`.
- `dirs`: Lists directories recursively.
- `sed`: Stream editor for filtering and transforming text.
- `which`: Locates a command.
- `export`: Sets environment variables. PowerShell equivalent: `Set-Item`.
- `pgrep`: Searches for processes by name. PowerShell equivalent: `Get-Process`.
- `grep`: Searches for patterns in files.
- `pkill`: Terminates processes by name.
- `head`: Displays the beginning of a file.
- `tail`: Displays the end of a file. 
- `unzip`: Extracts files from a zip archive. PowerShell equivalent: function `expand-archive`.
- `du`: Displays disk usage statistics.
- `ll`: Lists files in a directory.
- `df`: Displays disk space usage. PowerShell equivalent: `Get-Volume`.
- `reboot`: Reboots the system. 
- `poweroff`: Shuts down the system. 
- `cd...`: Changes the directory to the parent's parent directory.
- `cd....`: Changes the directory to the parent's parent's parent directory.
- `md5`: Computes the MD5 hash of a file.
- `sha1`: Computes the SHA1 hash of a file.
- `sha256`: Computes the SHA256 hash of a file.
- `uptime`: Displays system uptime.
- `ssh-copy-key`: Copies SSH public keys to a remote server.
- `top`: Interactive process viewer (press c/h/n/p/w to change sorting, q to quit).
- `touch`: Updates timestamp or creates file if missing.
- `explrestart`: Restarts Windows Explorer.
- `expl`: Opens File Explorer at the current location.
- `Get-PubIP`: Retrieves the public IP address.
- `Get-PrivIP`: Retrieves the private IP address.
- `gitpush`: Also known as lazy-git, pulls, adds all, commits the message after gitpush and then pushes.

## Differences from unix-pwsh (PowerShell 7) 🔄
This port intentionally removes or replaces everything that cannot work on Windows PowerShell 5.1:

- **No deferred loading**: the runspace-based deferred-loading trick relies on PowerShell 7 internals; functions are loaded synchronously instead.
- **No `Microsoft.WinGet.CommandNotFound`** module: it requires the PowerShell 7.4+ feedback subsystem.
- **No PowerShell 7 bootstrap**: the original installer installs pwsh 7 and relaunches into it; this port runs natively on Windows PowerShell 5.1.
- **TLS 1.2 is enforced** at the top of every entry point (including background jobs), because 5.1 defaults to TLS 1.0/1.1 which GitHub and PSGallery reject.
- **All web requests use `-UseBasicParsing`** so they work on machines where Internet Explorer was never initialised.
- **Fallback prompt**: when Oh My Posh is missing, fails, or the host is the PowerShell ISE (no ANSI support), a built-in prompt with the current path and Git branch is used.
- **`exit` was removed from profile code** so a failed initialisation can never close your console window.

## Contributing 🤝
- Feel free to fork, modify, and contribute improvements or additional features.
- For any issues, questions, or help, please create an issue in the repository. 💬
- Huge thanks to CrazyWolf13 for the original [unix-pwsh](https://github.com/CrazyWolf13/unix-pwsh) project and to fsackur for the deferred-loading guide used there:
> [https://fsackur.github.io/2023/11/20/Deferred-profile-loading-for-better-performance](https://fsackur.github.io/2023/11/20/Deferred-profile-loading-for-better-performance/)


## Personalization 🎨
- Customise the scripts according to personal preferences or specific system requirements.
- To use a forked version, update the `githubUser` variable to point to your own forked repository.
- To make your own name appear on the Welcome Screen, just fork this repo and edit the main file located in the unix-ps5 folder and edit the variable `$name` to your own name.
- To insert your own OhMyPosh config, just fork the repo and change the URL in the main file to your own.

## License 📜
This project is licensed under the [MIT License](LICENSE).


---

*Ported from unix-pwsh, originally developed by CrazyWolf13 with ❤️*
