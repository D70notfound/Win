#Requires -RunAsAdministrator
<#
.SYNOPSIS
    WindowsSetup.ps1 - Automatisches Windows Setup Script
    Apps installieren (manueller Wizard) + Privacy + Security Hardening + Treiber
.NOTES
    STARTEN:
    Rechtsklick auf die Datei -> "Mit PowerShell als Administrator ausfuehren"
    ODER PowerShell als Admin oeffnen und eingeben:
    Set-ExecutionPolicy Bypass -Scope Process -Force; .\WindowsSetup.ps1
#>

$Host.UI.RawUI.WindowTitle = "Windows Setup"
$ErrorActionPreference = "SilentlyContinue"

# ============================================================
#  HELPER FUNKTIONEN
# ============================================================
function Write-Header {
    Clear-Host
    Write-Host ""
    Write-Host "  ============================================================" -ForegroundColor Cyan
    Write-Host "   WINDOWS SETUP  |  Apps + Privacy + Security + Treiber" -ForegroundColor Cyan
    Write-Host "  ============================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  Benutzer: $env:USERNAME  |  $(Get-Date -Format 'dd.MM.yyyy HH:mm')" -ForegroundColor DarkGray
    Write-Host ""
}

function Write-Section([string]$title) {
    Write-Host ""
    Write-Host "  ------------------------------------------------------------" -ForegroundColor DarkCyan
    Write-Host "   >> $title" -ForegroundColor Cyan
    Write-Host "  ------------------------------------------------------------" -ForegroundColor DarkCyan
    Write-Host ""
}

function Write-Step([string]$msg)  { Write-Host "  [ .. ] $msg" -ForegroundColor Yellow }
function Write-OK([string]$msg)    { Write-Host "  [ OK ] $msg" -ForegroundColor Green }
function Write-SKIP([string]$msg)  { Write-Host "  [ -- ] $msg" -ForegroundColor DarkGray }
function Write-WARN([string]$msg)  { Write-Host "  [ !! ] $msg" -ForegroundColor DarkYellow }

function Wait-ForInstaller([string]$appName) {
    Write-Host ""
    Write-Host "  *** $appName Installer geoeffnet ***" -ForegroundColor Cyan
    Write-Host "  Installiere manuell: Pfad, Optionen und Haken selbst setzen." -ForegroundColor White
    Write-Host "  Wenn du FERTIG bist -> [ENTER] druecken" -ForegroundColor Yellow
    Read-Host "  [ENTER]" | Out-Null
    Write-Host ""
}

function Ensure-RegistryPath([string]$path) {
    If (!(Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
}

# ============================================================
#  WINGET PRUEFEN
# ============================================================
function Ensure-Winget {
    Write-Step "Pruefe winget..."
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-WARN "winget nicht gefunden!"
        Write-Host "  Bitte 'App Installer' aus dem Microsoft Store installieren:" -ForegroundColor White
        Write-Host "  https://aka.ms/getwinget" -ForegroundColor Cyan
        Write-Host "  Danach Script neu starten. [ENTER] zum Beenden..." -ForegroundColor Yellow
        Read-Host | Out-Null
        exit 1
    }
    Write-OK "winget OK: $(winget --version)"
}

# ============================================================
#  APP-LISTE
#  InteractiveOnly = $true  -> Installer-Fenster, du klickst selbst
#  InteractiveOnly = $false -> stille Installation (kein GUI-Wizard)
# ============================================================
$apps = @(

    # ---- GAMING ----
    @{
        Name            = "Steam"
        Id              = "Valve.Steam"
        Kategorie       = "Gaming"
        InteractiveOnly = $true
        Info            = "Installationspfad waehlen, z.B. D:\Steam"
    },
    @{
        Name            = "Epic Games Launcher"
        Id              = "EpicGames.EpicGamesLauncher"
        Kategorie       = "Gaming"
        InteractiveOnly = $true
        Info            = "Installationspfad waehlen"
    },

    # ---- HARDWARE / TREIBER ----
    @{
        Name            = "AMD Software: Adrenalin Edition"
        Id              = "AdvancedMicroDevices.AMDSoftwareAdrenalinEdition"
        Kategorie       = "Hardware"
        InteractiveOnly = $true
        Info            = "Installationspfad waehlen - GPU-Treiber + Overlay + Radeon-Features"
    },

    # ---- BROWSER ----
    @{
        Name            = "Google Chrome"
        Id              = "Google.Chrome"
        Kategorie       = "Browser"
        InteractiveOnly = $false
        Info            = "Automatische stille Installation"
    },
    @{
        Name            = "Mozilla Firefox"
        Id              = "Mozilla.Firefox"
        Kategorie       = "Browser"
        InteractiveOnly = $true
        Info            = "Installationspfad + Startoptionen waehlen"
    },
    @{
        Name            = "Brave Browser"
        Id              = "Brave.Brave"
        Kategorie       = "Browser"
        InteractiveOnly = $false
        Info            = "Automatische stille Installation"
    },

    # ---- TOOLS ----
    @{
        Name            = "7-Zip"
        Id              = "7zip.7zip"
        Kategorie       = "Tools"
        InteractiveOnly = $true
        Info            = "Installationspfad waehlen"
    },
    @{
        Name            = "VLC Media Player"
        Id              = "VideoLAN.VLC"
        Kategorie       = "Tools"
        InteractiveOnly = $true
        Info            = "Dateizuordnungen selbst auswaehlen"
    },
    @{
        Name            = "Discord"
        Id              = "Discord.Discord"
        Kategorie       = "Tools"
        InteractiveOnly = $false
        Info            = "Automatisch (kein Pfad-Wizard bei Discord)"
    },
    @{
        Name            = "OBS Studio"
        Id              = "OBSProject.OBSStudio"
        Kategorie       = "Tools"
        InteractiveOnly = $true
        Info            = "Installationspfad + Plugin-Optionen waehlen"
    },
    @{
        Name            = "Notepad++"
        Id              = "Notepad++.Notepad++"
        Kategorie       = "Tools"
        InteractiveOnly = $true
        Info            = "Installationspfad + Sprachplugins auswaehlen"
    },
    @{
        Name            = "qBittorrent"
        Id              = "qBittorrent.qBittorrent"
        Kategorie       = "Tools"
        InteractiveOnly = $true
        Info            = "Installationspfad waehlen (Download-Pfad spaeter in den Einstellungen)"
    },

    # ---- ENTWICKLUNG ----
    @{
        Name            = "Git"
        Id              = "Git.Git"
        Kategorie       = "Dev"
        InteractiveOnly = $true
        Info            = "WICHTIG: Standard-Editor + PATH-Option waehlen (empfohlen: Git from command line)"
    },
    @{
        Name            = "Visual Studio Code"
        Id              = "Microsoft.VisualStudioCode"
        Kategorie       = "Dev"
        InteractiveOnly = $true
        Info            = "Haken setzen: 'PATH hinzufuegen' + 'Im Explorer-Kontextmenue anzeigen'"
    },
    @{
        Name            = "Python 3.12"
        Id              = "Python.Python.3.12"
        Kategorie       = "Dev"
        InteractiveOnly = $true
        Info            = "WICHTIG: Haken 'Add Python to PATH' unbedingt setzen! Dann Installationspfad waehlen"
    },
    @{
        Name            = "Windows Terminal"
        Id              = "Microsoft.WindowsTerminal"
        Kategorie       = "Dev"
        InteractiveOnly = $false
        Info            = "Automatisch (Microsoft Store App)"
    },

    # ---- SECURITY ----
    @{
        Name            = "ProtonVPN"
        Id              = "ProtonTechnologies.ProtonVPN"
        Kategorie       = "Security"
        InteractiveOnly = $true
        Info            = "Installationspfad waehlen"
    }
)

# ============================================================
#  APP INSTALLATION
# ============================================================
function Install-Apps {
    Write-Section "APP INSTALLATION"

    $kategorien = $apps | Select-Object -ExpandProperty Kategorie -Unique

    Write-Host "  Legende:  [Manuell] = Du klickst selbst durch den Installer" -ForegroundColor White
    Write-Host "            [Auto]    = Stille Installation, kein GUI" -ForegroundColor White
    Write-Host ""

    $idx = 1
    $indexMap = @{}
    foreach ($kat in $kategorien) {
        Write-Host "  -- $kat --" -ForegroundColor DarkCyan
        foreach ($app in ($apps | Where-Object { $_.Kategorie -eq $kat })) {
            $modus = if ($app.InteractiveOnly) { "[Manuell]" } else { "[Auto]   " }
            Write-Host ("  {0,2}.  {1} {2}" -f $idx, $modus, $app.Name) -ForegroundColor Gray
            Write-Host "        $($app.Info)" -ForegroundColor DarkGray
            $indexMap[$idx] = $app
            $idx++
        }
        Write-Host ""
    }

    Write-Host "  [A] Alle installieren" -ForegroundColor Yellow
    Write-Host "  [S] Auswahl: Nummern eingeben, getrennt durch Leerzeichen (z.B.: 1 3 7 12)" -ForegroundColor Yellow
    Write-Host "  [X] Ueberspringen" -ForegroundColor Yellow
    Write-Host ""
    $choice = Read-Host "  Wahl"

    if ($choice -match "^[Xx]$") { Write-SKIP "Uebersprungen."; return }

    $toInstall = @()
    if ($choice -match "^[Aa]$") {
        $toInstall = $apps
    } else {
        $nums = $choice -split '\s+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ }
        foreach ($n in $nums) {
            if ($indexMap.ContainsKey($n)) { $toInstall += $indexMap[$n] }
        }
        if ($toInstall.Count -eq 0) { Write-WARN "Keine gueltigen Nummern. Ueberspringe."; return }
    }

    Write-Host ""
    Write-Host "  $($toInstall.Count) App(s) werden gestartet." -ForegroundColor White
    Write-Host ""

    foreach ($app in $toInstall) {
        Write-Host "  ────────────────────────────────────────" -ForegroundColor DarkGray
        Write-Step "Starte: $($app.Name)"
        Write-Host "  Hinweis: $($app.Info)" -ForegroundColor DarkGray
        Write-Host ""

        if ($app.InteractiveOnly) {
            Start-Process "winget" -ArgumentList "install --id `"$($app.Id)`" --accept-source-agreements --accept-package-agreements"
            Wait-ForInstaller $app.Name
        } else {
            Write-Step "Installiere still: $($app.Name)..."
            winget install --id "$($app.Id)" --silent --accept-source-agreements --accept-package-agreements 2>&1 | Out-Null
            if ($LASTEXITCODE -eq 0) {
                Write-OK "$($app.Name) installiert"
            } elseif ($LASTEXITCODE -eq -1978335189) {
                Write-OK "$($app.Name) bereits vorhanden"
            } else {
                Write-WARN "$($app.Name) - Exitcode: $LASTEXITCODE (moeglicherweise bereits installiert)"
            }
        }
    }

    Write-OK "App-Installation abgeschlossen!"
}

# ============================================================
#  TREIBER AKTUALISIEREN
# ============================================================
function Update-Drivers {
    Write-Section "TREIBER AKTUALISIEREN"

    if (-not (Get-Module -ListAvailable -Name PSWindowsUpdate)) {
        Write-Step "Installiere PSWindowsUpdate Modul (einmalig)..."
        Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force | Out-Null
        Install-Module -Name PSWindowsUpdate -Force -Scope CurrentUser | Out-Null
        Write-OK "PSWindowsUpdate Modul installiert"
    }

    Import-Module PSWindowsUpdate -ErrorAction SilentlyContinue

    Write-Step "Suche nach Treiber-Updates via Windows Update..."
    $driverUpdates = Get-WindowsUpdate -Category "Drivers" -MicrosoftUpdate -ErrorAction SilentlyContinue

    if ($driverUpdates -and $driverUpdates.Count -gt 0) {
        Write-Host "  $($driverUpdates.Count) Treiber-Update(s) gefunden:" -ForegroundColor White
        foreach ($upd in $driverUpdates) {
            Write-Host "    - $($upd.Title)" -ForegroundColor Gray
        }
        Write-Host ""
        Write-Step "Installiere Treiber-Updates (kein automatischer Neustart)..."
        Install-WindowsUpdate -Category "Drivers" -MicrosoftUpdate -AcceptAll -AutoReboot:$false -ErrorAction SilentlyContinue | Out-Null
        Write-OK "Treiber-Updates installiert"
    } else {
        Write-SKIP "Keine neuen Treiber-Updates ueber Windows Update gefunden"
    }

    Write-Step "Aktualisiere alle installierten Programme via winget..."
    Write-Host "  (Laeuft im Hintergrund, bitte warten...)" -ForegroundColor DarkGray
    winget upgrade --all --silent --accept-source-agreements --accept-package-agreements
    Write-OK "Alle Programme auf dem neuesten Stand"

    Write-Host ""
    Write-WARN "Neustart empfohlen damit alle neuen Treiber aktiv werden!"
}

# ============================================================
#  TELEMETRY & PRIVACY
# ============================================================
function Disable-Telemetry {
    Write-Section "TELEMETRY & DATENSCHUTZ DEAKTIVIEREN"

    Write-Step "Telemetry Level 0 setzen..."
    Ensure-RegistryPath "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name "AllowTelemetry" -Value 0 -Type DWord -Force
    Ensure-RegistryPath "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection"
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection" -Name "AllowTelemetry" -Value 0 -Type DWord -Force
    Write-OK "Telemetry = 0"

    Write-Step "DiagTrack-Dienst stoppen + deaktivieren..."
    Stop-Service -Name "DiagTrack" -Force
    Set-Service  -Name "DiagTrack" -StartupType Disabled
    Stop-Service -Name "dmwappushservice" -Force
    Set-Service  -Name "dmwappushservice" -StartupType Disabled
    Write-OK "DiagTrack + dmwappushservice deaktiviert"

    Write-Step "Werbe-ID deaktivieren..."
    Ensure-RegistryPath "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo"
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Name "Enabled" -Value 0 -Type DWord
    Write-OK "Werbe-ID aus"

    Write-Step "Cortana + Cloud-Suche deaktivieren..."
    Ensure-RegistryPath "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search"
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" -Name "AllowCortana"             -Value 0 -Type DWord
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" -Name "AllowCortanaAboveLock"    -Value 0 -Type DWord
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" -Name "AllowSearchToUseLocation" -Value 0 -Type DWord
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" -Name "ConnectedSearchUseWeb"    -Value 0 -Type DWord
    Write-OK "Cortana deaktiviert"

    Write-Step "Aktivitaetsverlauf (Timeline) deaktivieren..."
    Ensure-RegistryPath "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System"
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Name "EnableActivityFeed"    -Value 0 -Type DWord -Force
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Name "PublishUserActivities" -Value 0 -Type DWord -Force
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Name "UploadUserActivities"  -Value 0 -Type DWord -Force
    Write-OK "Timeline deaktiviert"

    Write-Step "Feedback-Anfragen deaktivieren..."
    Ensure-RegistryPath "HKCU:\SOFTWARE\Microsoft\Siuf\Rules"
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Siuf\Rules" -Name "NumberOfSIUFInPeriod" -Value 0 -Type DWord
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Siuf\Rules" -Name "PeriodInNanoSeconds"  -Value 0 -Type DWord
    Write-OK "Feedback aus"

    Write-Step "Standortdienste deaktivieren..."
    $locPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location"
    Ensure-RegistryPath $locPath
    Set-ItemProperty -Path $locPath -Name "Value" -Value "Deny" -Type String -Force
    $locPathU = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location"
    Ensure-RegistryPath $locPathU
    Set-ItemProperty -Path $locPathU -Name "Value" -Value "Deny" -Type String -Force
    Write-OK "Standort deaktiviert"

    Write-Step "Kamera-App-Zugriff sperren..."
    $camPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\webcam"
    Ensure-RegistryPath $camPath
    Set-ItemProperty -Path $camPath -Name "Value" -Value "Deny" -Type String -Force
    Write-OK "Kamera gesperrt (manuell freigeben wenn benoetigt)"

    Write-Step "Mikrofon-App-Zugriff einschraenken..."
    $micPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone"
    Ensure-RegistryPath $micPath
    Set-ItemProperty -Path $micPath -Name "Value" -Value "Deny" -Type String -Force
    Write-OK "Mikrofon gesperrt (fuer Discord/OBS manuell freigeben)"

    Write-Step "Spracheingabe-Personalisierung deaktivieren..."
    Ensure-RegistryPath "HKCU:\SOFTWARE\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy"
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy" -Name "HasAccepted" -Value 0 -Type DWord -Force
    Write-OK "Sprachdaten aus"

    Write-Step "Handschrift/Tipp-Daten-Sammlung deaktivieren..."
    Ensure-RegistryPath "HKCU:\SOFTWARE\Microsoft\InputPersonalization"
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\InputPersonalization" -Name "RestrictImplicitInkCollection"  -Value 1 -Type DWord
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\InputPersonalization" -Name "RestrictImplicitTextCollection" -Value 1 -Type DWord
    Ensure-RegistryPath "HKCU:\SOFTWARE\Microsoft\InputPersonalization\TrainedDataStore"
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\InputPersonalization\TrainedDataStore" -Name "HarvestContacts" -Value 0 -Type DWord
    Write-OK "Eingabe-Personalisierung aus"

    Write-Step "Cloud-Tips & Consumer-Features deaktivieren..."
    Ensure-RegistryPath "HKCU:\SOFTWARE\Policies\Microsoft\Windows\CloudContent"
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableWindowsConsumerFeatures" -Value 1 -Type DWord
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableSoftLanding"             -Value 1 -Type DWord
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableCloudOptimizedContent"   -Value 1 -Type DWord
    Write-OK "Cloud-Tips aus"

    Write-Step "AutoPlay/AutoRun sperren..."
    Ensure-RegistryPath "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers"
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers" -Name "DisableAutoplay" -Value 1 -Type DWord -Force
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer" -Name "NoDriveTypeAutoRun" -Value 255 -Type DWord -Force
    Write-OK "AutoPlay/AutoRun gesperrt"

    Write-Step "CEIP (Kundenerfahrungsprogramm) deaktivieren..."
    Ensure-RegistryPath "HKLM:\SOFTWARE\Policies\Microsoft\SQMClient\Windows"
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\SQMClient\Windows" -Name "CEIPEnable" -Value 0 -Type DWord
    Write-OK "CEIP aus"

    Write-Step "Windows Fehlerberichterstattung deaktivieren..."
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting" -Name "Disabled" -Value 1 -Type DWord -Force
    Ensure-RegistryPath "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting"
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting" -Name "Disabled" -Value 1 -Type DWord
    Write-OK "Fehlerberichterstattung aus"
}

# ============================================================
#  WINDOWS OPTIMIERUNGEN
# ============================================================
function Optimize-Windows {
    Write-Section "WINDOWS OPTIMIERUNGEN"

    Write-Step "Visuelle Effekte auf beste Performance setzen..."
    $perfKey = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects"
    Ensure-RegistryPath $perfKey
    Set-ItemProperty -Path $perfKey -Name "VisualFXSetting" -Value 2 -Type DWord
    $advKey = "HKCU:\Control Panel\Desktop"
    Set-ItemProperty -Path $advKey -Name "DragFullWindows"    -Value "0"
    Set-ItemProperty -Path $advKey -Name "MenuShowDelay"      -Value "0"
    Set-ItemProperty -Path $advKey -Name "UserPreferencesMask" -Value ([byte[]](0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00)) -Type Binary
    Write-OK "Visuelle Effekte optimiert"

    Write-Step "Energieplan auf 'Hohe Leistung' setzen..."
    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null
    if ($LASTEXITCODE -ne 0) {
        powercfg /duplicatescheme 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null
        powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null
    }
    Write-OK "Energieplan: Hohe Leistung"

    Write-Step "Schnellstart deaktivieren (empfohlen fuer Dual-Boot & Treiber)..."
    Ensure-RegistryPath "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power"
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power" -Name "HiberbootEnabled" -Value 0 -Type DWord
    Write-OK "Schnellstart deaktiviert"

    Write-Step "Suchindexierung auf Systemlaufwerk einschraenken..."
    $indexSvc = Get-Service -Name "WSearch" -ErrorAction SilentlyContinue
    if ($indexSvc) {
        Stop-Service -Name "WSearch" -Force
        Set-Service  -Name "WSearch" -StartupType Manual
        Write-OK "Windows Search auf Manuell gesetzt (Start bei Bedarf)"
    } else {
        Write-SKIP "WSearch-Dienst nicht gefunden"
    }

    Write-Step "Prefetch + Superfetch (SysMain) fuer SSDs optimieren..."
    $sysmain = Get-Service -Name "SysMain" -ErrorAction SilentlyContinue
    if ($sysmain) {
        Stop-Service -Name "SysMain" -Force
        Set-Service  -Name "SysMain" -StartupType Disabled
        Write-OK "SysMain (Superfetch) deaktiviert"
    }

    Write-Step "Paging Executive im RAM behalten..."
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" -Name "DisablePagingExecutive" -Value 1 -Type DWord
    Write-OK "Paging Executive optimiert"

    Write-Step "Netzwerk-Throttling fuer Gaming deaktivieren..."
    Ensure-RegistryPath "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" -Name "NetworkThrottlingIndex" -Value 0xffffffff -Type DWord
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" -Name "SystemResponsiveness"   -Value 0 -Type DWord
    Write-OK "Netzwerk-Throttling deaktiviert"

    Write-Step "Gaming-Systemprofile optimieren..."
    $gameTaskKey = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games"
    Ensure-RegistryPath $gameTaskKey
    Set-ItemProperty -Path $gameTaskKey -Name "Affinity"           -Value 0          -Type DWord
    Set-ItemProperty -Path $gameTaskKey -Name "Background Only"    -Value "False"     -Type String
    Set-ItemProperty -Path $gameTaskKey -Name "Clock Rate"         -Value 2710        -Type DWord
    Set-ItemProperty -Path $gameTaskKey -Name "GPU Priority"       -Value 8          -Type DWord
    Set-ItemProperty -Path $gameTaskKey -Name "Priority"           -Value 6          -Type DWord
    Set-ItemProperty -Path $gameTaskKey -Name "Scheduling Category"-Value "High"     -Type String
    Set-ItemProperty -Path $gameTaskKey -Name "SFIO Priority"      -Value "High"     -Type String
    Write-OK "Gaming-Systemprofile gesetzt"

    Write-Step "Xbox Game Bar deaktivieren..."
    Ensure-RegistryPath "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR"
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR" -Name "AppCaptureEnabled" -Value 0 -Type DWord
    Ensure-RegistryPath "HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR"
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR" -Name "AllowGameDVR" -Value 0 -Type DWord
    Write-OK "Xbox Game Bar deaktiviert"

    Write-Step "Nagle-Algorithmus deaktivieren (geringere Netzwerklatenz)..."
    $tcpPath = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces"
    Get-ChildItem -Path $tcpPath -ErrorAction SilentlyContinue | ForEach-Object {
        Set-ItemProperty -Path $_.PSPath -Name "TcpAckFrequency" -Value 1 -Type DWord -Force
        Set-ItemProperty -Path $_.PSPath -Name "TCPNoDelay"      -Value 1 -Type DWord -Force
    }
    Write-OK "Nagle-Algorithmus deaktiviert"

    Write-Step "Taskleiste bereinigen (Suchfeld, Widgets, Aufgabenansicht ausblenden)..."
    Ensure-RegistryPath "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search"
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" -Name "SearchboxTaskbarMode" -Value 0 -Type DWord
    Ensure-RegistryPath "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "ShowTaskViewButton" -Value 0 -Type DWord
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "TaskbarDa"          -Value 0 -Type DWord
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "TaskbarMn"          -Value 0 -Type DWord
    Write-OK "Taskleiste bereinigt"

    Write-Step "Dateiendungen im Explorer anzeigen..."
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "HideFileExt" -Value 0 -Type DWord
    Write-OK "Dateiendungen sichtbar"

    Write-Step "Versteckte Dateien/Ordner anzeigen..."
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "Hidden" -Value 1 -Type DWord
    Write-OK "Versteckte Elemente sichtbar"

    Write-Step "Altes Kontextmenue (Windows 10-Stil) wiederherstellen..."
    Ensure-RegistryPath "HKCU:\SOFTWARE\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32"
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32" -Name "(Default)" -Value "" -Type String
    Write-OK "Altes Kontextmenue aktiv (nach Neustart)"

    Write-OK "Windows-Optimierungen abgeschlossen!"
}

# ============================================================
#  SECURITY HARDENING
# ============================================================
function Harden-Security {
    Write-Section "SECURITY HARDENING"

    Write-Step "UAC auf maximale Stufe setzen..."
    Ensure-RegistryPath "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System"
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "ConsentPromptBehaviorAdmin"  -Value 2 -Type DWord
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "ConsentPromptBehaviorUser"   -Value 0 -Type DWord
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "EnableLUA"                   -Value 1 -Type DWord
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "PromptOnSecureDesktop"       -Value 1 -Type DWord
    Write-OK "UAC: Maximum"

    Write-Step "Windows Defender Echtzeit-Schutz sicherstellen..."
    Set-MpPreference -DisableRealtimeMonitoring $false -ErrorAction SilentlyContinue
    Set-MpPreference -EnableNetworkProtection Enabled  -ErrorAction SilentlyContinue
    Set-MpPreference -EnableControlledFolderAccess Enabled -ErrorAction SilentlyContinue
    Write-OK "Defender Echtzeit-Schutz + Netzwerkschutz aktiv"

    Write-Step "Spectre/Meltdown Mitigations aktivieren..."
    Ensure-RegistryPath "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management"
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" -Name "FeatureSettingsOverride"     -Value 0 -Type DWord
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" -Name "FeatureSettingsOverrideMask" -Value 3 -Type DWord
    Write-OK "Spectre/Meltdown Mitigations aktiv"

    Write-Step "SMBv1 deaktivieren (Ransomware-Vektor)..."
    Disable-WindowsOptionalFeature -Online -FeatureName "SMB1Protocol" -NoRestart -ErrorAction SilentlyContinue | Out-Null
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters" -Name "SMB1" -Value 0 -Type DWord -Force
    Write-OK "SMBv1 deaktiviert"

    Write-Step "Remote Desktop deaktivieren (falls nicht benoetigt)..."
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server" -Name "fDenyTSConnections" -Value 1 -Type DWord -Force
    Write-OK "Remote Desktop deaktiviert"

    Write-Step "PowerShell-Script-Ausfuehrung auf RemoteSigned einschraenken..."
    Set-ExecutionPolicy RemoteSigned -Scope LocalMachine -Force -ErrorAction SilentlyContinue
    Write-OK "ExecutionPolicy: RemoteSigned"

    Write-Step "NetBIOS ueber TCP/IP deaktivieren..."
    $adapters = Get-WmiObject -Class Win32_NetworkAdapterConfiguration -ErrorAction SilentlyContinue
    foreach ($adapter in ($adapters | Where-Object { $_.IPEnabled })) {
        $adapter.SetTcpipNetbios(2) | Out-Null
    }
    Write-OK "NetBIOS deaktiviert"

    Write-Step "LLMNR deaktivieren (verhindert Credential-Leaks)..."
    Ensure-RegistryPath "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient"
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient" -Name "EnableMulticast" -Value 0 -Type DWord
    Write-OK "LLMNR deaktiviert"

    Write-Step "Windows Script Host deaktivieren (VBScript/JScript-Angriffe)..."
    Ensure-RegistryPath "HKLM:\SOFTWARE\Microsoft\Windows Script Host\Settings"
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows Script Host\Settings" -Name "Enabled" -Value 0 -Type DWord
    Write-OK "Windows Script Host deaktiviert"

    Write-Step "Ausfuehren aus Temp-Ordnern durch Firewall-Regel einschraenken..."
    netsh advfirewall firewall add rule name="Block Temp EXE" dir=out action=block program="%TEMP%\*.exe" enable=yes 2>$null | Out-Null
    Write-OK "Firewall-Regel fuer Temp-Ordner gesetzt"

    Write-Step "Audit-Richtlinien aktivieren (Anmeldevorgaenge protokollieren)..."
    auditpol /set /subcategory:"Logon"         /success:enable /failure:enable 2>$null | Out-Null
    auditpol /set /subcategory:"Logoff"        /success:enable                 2>$null | Out-Null
    auditpol /set /subcategory:"Account Lockout" /success:enable /failure:enable 2>$null | Out-Null
    Write-OK "Audit-Protokollierung aktiviert"

    Write-Step "Gastkonten deaktivieren..."
    net user Guest /active:no 2>$null | Out-Null
    Write-OK "Gastkonto deaktiviert"

    Write-Step "Leere Passwoerter sperren..."
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" -Name "LimitBlankPasswordUse" -Value 1 -Type DWord -Force
    Write-OK "Leere Passwoerter gesperrt"

    Write-Step "Passwort-Richtlinie verschaerfen (min. 12 Zeichen, Komplexitaet)..."
    net accounts /minpwlen:12 /maxpwage:180 /minpwage:1 /uniquepw:5 2>$null | Out-Null
    Write-OK "Passwort-Richtlinie gesetzt"

    Write-OK "Security Hardening abgeschlossen!"
}

# ============================================================
#  ALLES AUF EINMAL
# ============================================================
function Run-All {
    Ensure-Winget
    Install-Apps
    Update-Drivers
    Disable-Telemetry
    Optimize-Windows
    Harden-Security
}

# ============================================================
#  HAUPTMENUE
# ============================================================
Write-Header

Write-Host "  Was soll gemacht werden?" -ForegroundColor White
Write-Host ""
Write-Host "  [1]  Apps installieren (manueller Wizard + Auto)" -ForegroundColor Gray
Write-Host "  [2]  Treiber & Programme aktualisieren" -ForegroundColor Gray
Write-Host "  [3]  Telemetry & Datenschutz deaktivieren" -ForegroundColor Gray
Write-Host "  [4]  Windows Optimierungen (Performance, Gaming, UI)" -ForegroundColor Gray
Write-Host "  [5]  Security Hardening" -ForegroundColor Gray
Write-Host "  [A]  ALLES ausfuehren (empfohlen fuer Neuinstallation)" -ForegroundColor Yellow
Write-Host "  [X]  Beenden" -ForegroundColor DarkGray
Write-Host ""

$menuChoice = Read-Host "  Wahl"

switch ($menuChoice.ToUpper()) {
    "1" { Ensure-Winget; Install-Apps }
    "2" { Update-Drivers }
    "3" { Disable-Telemetry }
    "4" { Optimize-Windows }
    "5" { Harden-Security }
    "A" { Run-All }
    "X" { Write-Host "  Beendet." -ForegroundColor DarkGray; exit 0 }
    default { Write-WARN "Ungueltige Eingabe. Script wird beendet." }
}

Write-Host ""
Write-Host "  ============================================================" -ForegroundColor Cyan
Write-Host "   FERTIG! Neustart empfohlen um alle Aenderungen zu aktivieren." -ForegroundColor Cyan
Write-Host "  ============================================================" -ForegroundColor Cyan
Write-Host ""
$restart = Read-Host "  Jetzt neu starten? [J/N]"
if ($restart -match "^[Jj]$") {
    Write-Host "  System wird in 10 Sekunden neu gestartet..." -ForegroundColor Yellow
    shutdown /r /t 10 /c "Windows Setup abgeschlossen - Neustart"
} else {
    Write-Host "  Kein Neustart. Bitte manuell neu starten wenn moeglich." -ForegroundColor DarkGray
}
