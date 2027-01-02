#Requires -Version 5.1
<#
.SYNOPSIS
    Holt den neuesten Stand von HadesCoop und zeigt die offenen Windows-Aufgaben.
.DESCRIPTION
    Für den sporadischen Windows-PC. Das Skript ändert keine Repo-Dateien, macht
    keinen Push, startet keine Logins und braucht kein gh.
#>
[CmdletBinding()]
param(
    [string]$Dir = (Join-Path $HOME 'HadesCoopWorker')
)

$RepoUrl = 'https://github.com/jonash380381-tech/HadesCoop.git'
$Branch = 'coop-0.5.0-test'
$IssuesUrl = 'https://api.github.com/repos/jonash380381-tech/HadesCoop/issues?state=open&labels=worker-windows&per_page=100'

Write-Host "HadesCoop Windows-Arbeiter"
Write-Host "Arbeitsordner: $Dir"

# 1. Repo holen oder aktualisieren.
$gitCommand = Get-Command git -ErrorAction SilentlyContinue

if (-not $gitCommand) {
    Write-Host ""
    Write-Host "git fehlt. Bitte Git für Windows installieren: https://git-scm.com/download/win"
} elseif (-not (Test-Path -LiteralPath $Dir)) {
    Write-Host ""
    Write-Host "Repo fehlt. Klone Zweig $Branch ..."
    & git clone --branch $Branch --single-branch $RepoUrl -- $Dir
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Repo geklont."
    } else {
        Write-Host "Klonen hat nicht geklappt. Prüfe Internet, Schreibrechte und den Pfad."
    }
} elseif (-not (Test-Path -LiteralPath (Join-Path $Dir '.git'))) {
    Write-Host ""
    Write-Host "Stopp: Der Ordner $Dir existiert, ist aber kein Git-Repo."
    Write-Host "Nimm einen anderen -Dir oder verschiebe den Ordner."
    exit 1
} else {
    $branchNow = & git -C $Dir rev-parse --abbrev-ref HEAD
    if ($LASTEXITCODE -ne 0) {
        Write-Host ""
        Write-Host "Stopp: Das Repo in $Dir antwortet nicht auf git. Bitte den Ordner prüfen."
        exit 1
    }
    $branchNow = ([string]($branchNow | Select-Object -First 1)).Trim()
    if ($branchNow -ne $Branch) {
        Write-Host ""
        Write-Host "Stopp: Das Repo steht auf Zweig '$branchNow' statt '$Branch'."
        Write-Host "Bitte auf '$Branch' wechseln oder einen anderen -Dir nehmen. Das Skript ändert nichts."
        exit 1
    }

    $localChanges = & git -C $Dir status --porcelain
    if ($LASTEXITCODE -ne 0) {
        Write-Host ""
        Write-Host "Stopp: git status hat nicht geklappt. Bitte den Ordner prüfen."
        exit 1
    }
    if ($localChanges) {
        Write-Host ""
        Write-Host "Stopp: Im Repo gibt es lokale Änderungen. Das Skript überschreibt nichts."
        Write-Host "Bitte Änderungen sichern oder verwerfen und erneut starten:"
        Write-Host "  git -C `"$Dir`" status"
        exit 1
    }

    Write-Host ""
    Write-Host "Hole neuesten Stand (fetch und pull --ff-only) ..."
    & git -C $Dir fetch origin $Branch
    if ($LASTEXITCODE -ne 0) {
        Write-Host "git fetch hat nicht geklappt. Prüfe Internet. Das Skript nutzt den Stand, der schon da ist."
    } else {
        & git -C $Dir pull --ff-only origin $Branch
        if ($LASTEXITCODE -ne 0) {
            Write-Host ""
            Write-Host "Stopp: git pull --ff-only hat nicht geklappt."
            Write-Host "Das Repo ist vermutlich auseinandergelaufen oder hat lokale Commits. Das Skript ändert nichts."
            Write-Host "Bitte prüfen mit: git -C `"$Dir`" status"
            exit 1
        }
    }
}

# 2. Offene Aufgaben über die öffentliche GitHub-API holen.
Write-Host ""
Write-Host "== Offene Windows-Aufgaben =="
$openTaskCount = 0
$apiFailed = $false
$firstTaskNumber = $null

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $headers = @{
        'Accept' = 'application/vnd.github+json'
        'User-Agent' = 'HadesCoop-Windows-Worker'
    }
    $response = Invoke-RestMethod -Uri $IssuesUrl -Headers $headers -Method Get -TimeoutSec 20
    if ($null -eq $response) {
        $response = @()
    }
    $issues = @($response | Where-Object { $null -ne $_ -and -not ($_.pull_request) } | Sort-Object -Property number)
    $openTaskCount = $issues.Count
    if ($openTaskCount -eq 0) {
        Write-Host "Keine offenen Aufgaben mit Label worker-windows. Alles erledigt."
    } else {
        $firstTaskNumber = $issues[0].number
        Write-Host ("{0} offene Aufgabe(n) mit Label worker-windows:" -f $openTaskCount)
        foreach ($issue in $issues) {
            Write-Host ""
            Write-Host ("#{0} {1}" -f $issue.number, $issue.title)
            Write-Host ("Link: {0}" -f $issue.html_url)
            if ($issue.body) {
                Write-Host $issue.body
            } else {
                Write-Host "(Kein Text im Issue.)"
            }
        }
    }
} catch {
    $apiFailed = $true
    Write-Host "Die GitHub-API ist gerade nicht erreichbar. Die Aufgaben konnten nicht geladen werden."
    Write-Host "Bitte später noch einmal versuchen. Im Browser: https://github.com/jonash380381-tech/HadesCoop/issues"
}

# 3. Werkzeuge prüfen.
Write-Host ""
Write-Host "== Werkzeuge =="
$missing = @()

if ($gitCommand) {
    Write-Host ("[OK]    git ({0})" -f $gitCommand.Source)
} else {
    Write-Host "[FEHLT] git - Git für Windows installieren: https://git-scm.com/download/win"
    $missing += 'git'
}

$vsInstall = $null
if (${env:ProgramFiles(x86)}) {
    $vsWhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (Test-Path -LiteralPath $vsWhere) {
        try {
            $foundVs = & $vsWhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
            if ($LASTEXITCODE -eq 0 -and $foundVs) {
                $vsInstall = ([string]($foundVs | Select-Object -First 1)).Trim()
            }
        } catch {
            $vsInstall = $null
        }
    }
}
if (-not $vsInstall) {
    $clCommand = Get-Command cl.exe -ErrorAction SilentlyContinue
    if ($clCommand) {
        $vsInstall = $clCommand.Source
    }
}
if ($vsInstall) {
    Write-Host ("[OK]    Visual Studio/MSVC ({0})" -f $vsInstall)
} else {
    Write-Host "[FEHLT] Visual Studio/MSVC - Visual Studio 2022 mit Arbeitslast 'Desktopentwicklung mit C++' installieren."
    $missing += 'Visual Studio/MSVC'
}

$cmakePath = $null
$cmakeCommand = Get-Command cmake -ErrorAction SilentlyContinue
if ($cmakeCommand) {
    $cmakePath = $cmakeCommand.Source
} elseif ($vsInstall -and (Test-Path -LiteralPath $vsInstall -PathType Container)) {
    $vsCmake = Join-Path $vsInstall 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'
    if (Test-Path -LiteralPath $vsCmake) {
        $cmakePath = $vsCmake
    }
}
if ($cmakePath) {
    Write-Host ("[OK]    cmake ({0})" -f $cmakePath)
} else {
    Write-Host "[FEHLT] cmake - im Visual Studio Installer die Komponente 'C++-CMake-Tools für Windows' nachinstallieren oder CMake installieren."
    $missing += 'cmake'
}

$hadesCandidates = @()
if (${env:ProgramFiles(x86)}) {
    $hadesCandidates += (Join-Path ${env:ProgramFiles(x86)} 'Steam\steamapps\common\Hades\Hades.exe')
}
if ($env:ProgramFiles) {
    $hadesCandidates += (Join-Path $env:ProgramFiles 'Steam\steamapps\common\Hades\Hades.exe')
}
$hadesPath = $null
foreach ($candidate in $hadesCandidates) {
    if (Test-Path -LiteralPath $candidate -PathType Leaf) {
        $hadesPath = $candidate
        break
    }
}
if ($hadesPath) {
    Write-Host ("[OK]    Hades gefunden ({0})" -f $hadesPath)
} else {
    Write-Host "[FEHLT] Hades nicht an den üblichen Steam-Pfaden gefunden. Andere Steam-Bibliothek oder Epic: Pfad selbst prüfen."
    $missing += 'Hades'
}

if ($missing.Count -eq 0) {
    Write-Host ""
    Write-Host "Werkzeuge: alles gefunden."
} else {
    Write-Host ""
    Write-Host ("Werkzeuge fehlen: {0}" -f ($missing -join ', '))
}

# 4. Hinweis auf Anleitung und nächsten Schritt.
Write-Host ""
Write-Host "== Nächster Schritt =="
Write-Host "Lies die Anleitung: docs\windows-worker.md"
Write-Host "Online: https://github.com/jonash380381-tech/HadesCoop/blob/coop-0.5.0-test/docs/windows-worker.md"
if ($apiFailed) {
    Write-Host "Die offenen Aufgaben stehen im Browser: https://github.com/jonash380381-tech/HadesCoop/issues"
} elseif ($openTaskCount -gt 0) {
    Write-Host ("Öffne Issue #{0}, schreibe kurz 'übernehme' hinein und starte mit der Arbeit." -f $firstTaskNumber)
} else {
    Write-Host "Zurzeit ist keine Aufgabe offen. Komm wieder, wenn ein Issue mit Label worker-windows da ist."
}
