Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$BaseDir = $PSScriptRoot
$ParentDir = Split-Path $BaseDir -Parent

# Journalisation (Log)
if (-not (Test-Path "C:\DOS_TMP")) { New-Item -ItemType Directory -Path "C:\DOS_TMP" -Force -ErrorAction SilentlyContinue | Out-Null }
$LogFile = Join-Path "C:\DOS_TMP" "dfend_launcher.log"

function Write-LauncherLog {
    param(
        [string]$Message,
        [ValidateSet("INFO", "WARN", "ERROR", "LAUNCH")][string]$Level = "INFO"
    )
    $Timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $Entry = "[$Timestamp] [$Level] $Message"
    try { Add-Content -Path $LogFile -Value $Entry -Encoding UTF8 -ErrorAction SilentlyContinue } catch {}
}

Write-LauncherLog "=== Démarrage D-Fend Reloaded (BaseDir: $BaseDir) ===" "INFO"

# Palette Ultra Dark / Agressif + Accent Violet Néon
$ColWindowBg    = [System.Drawing.Color]::FromArgb(13, 13, 16)
$ColHeaderBg    = [System.Drawing.Color]::FromArgb(8, 8, 10)
$ColSurfaceBg   = [System.Drawing.Color]::FromArgb(22, 22, 27)
$ColInputBg     = [System.Drawing.Color]::FromArgb(30, 30, 38)
$ColBorder      = [System.Drawing.Color]::FromArgb(55, 45, 75)
$ColAccent      = [System.Drawing.Color]::FromArgb(124, 58, 237)
$ColAccentHover = [System.Drawing.Color]::FromArgb(147, 51, 234)
$ColTextPrimary = [System.Drawing.Color]::FromArgb(245, 245, 247)
$ColTextMuted   = [System.Drawing.Color]::FromArgb(138, 134, 150)

# Génération vectorielle de l'icône Smiley Acid / Rave
function New-AcidSmileyIcon {
    param([int]$Size = 64)
    $Bmp = New-Object System.Drawing.Bitmap($Size, $Size)
    $G = [System.Drawing.Graphics]::FromImage($Bmp)
    $G.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias

    $NeonYellow = [System.Drawing.Color]::FromArgb(255, 234, 0)
    $BlackInk   = [System.Drawing.Color]::FromArgb(10, 10, 12)
    $PurpleGlow = [System.Drawing.Color]::FromArgb(147, 51, 234)

    $BrushYellow = New-Object System.Drawing.SolidBrush($NeonYellow)
    $BrushBlack  = New-Object System.Drawing.SolidBrush($BlackInk)
    $PenOutline  = New-Object System.Drawing.Pen($BlackInk, [Math]::Max(2, [int]($Size * 0.06)))
    $PenGlow     = New-Object System.Drawing.Pen($PurpleGlow, [Math]::Max(1, [int]($Size * 0.03)))

    $Margin = [int]($Size * 0.06)
    $Diam   = $Size - ($Margin * 2)

    $G.DrawEllipse($PenGlow, $Margin - 1, $Margin - 1, $Diam + 2, $Diam + 2)
    $G.FillEllipse($BrushYellow, $Margin, $Margin, $Diam, $Diam)
    $G.DrawEllipse($PenOutline, $Margin, $Margin, $Diam, $Diam)

    $EyeW = [int]($Size * 0.11)
    $EyeH = [int]($Size * 0.22)
    $EyeY = [int]($Size * 0.27)
    $G.FillEllipse($BrushBlack, [int]($Size * 0.31), $EyeY, $EyeW, $EyeH)
    $G.FillEllipse($BrushBlack, [int]($Size * 0.58), $EyeY, $EyeW, $EyeH)

    $SmilePen = New-Object System.Drawing.Pen($BlackInk, [Math]::Max(2, [int]($Size * 0.065)))
    $SmilePen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $SmilePen.EndCap   = [System.Drawing.Drawing2D.LineCap]::Round

    $SmileRect = New-Object System.Drawing.Rectangle([int]($Size * 0.23), [int]($Size * 0.24), [int]($Size * 0.54), [int]($Size * 0.50))
    $G.DrawArc($SmilePen, $SmileRect, 18, 144)

    $CreasePen = New-Object System.Drawing.Pen($BlackInk, [Math]::Max(1.5, $Size * 0.045))
    $CreasePen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $CreasePen.EndCap   = [System.Drawing.Drawing2D.LineCap]::Round
    $G.DrawLine($CreasePen, [int]($Size * 0.21), [int]($Size * 0.58), [int]($Size * 0.28), [int]($Size * 0.52))
    $G.DrawLine($CreasePen, [int]($Size * 0.79), [int]($Size * 0.58), [int]($Size * 0.72), [int]($Size * 0.52))

    $G.Dispose()
    return $Bmp
}

# 1. Détection automatique des dossiers portables (DOSBox + Confs)
$RootsCandidats = @($BaseDir, $ParentDir) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique
$CheminsPossibles = @(
    @{ DosBox = "D-Fend Reloaded\DOSBox\DOSBox.exe"; Confs = "D-Fend Reloaded\Confs"; Root = "D-Fend Reloaded" },
    @{ DosBox = "D-FendReloadedPortable\App\D-Fend Reloaded\DOSBox\DOSBox.exe"; Confs = "D-FendReloadedPortable\Data\Confs"; Root = "D-FendReloadedPortable\Data" },
    @{ DosBox = "DOSBox\DOSBox.exe"; Confs = "Confs"; Root = "." }
)

$DosBoxExe = $null
$ConfsPath = $null
$DFendRoot = $null

foreach ($R in $RootsCandidats) {
    $Trouve = $CheminsPossibles | Where-Object { Test-Path (Join-Path $R $_.DosBox) } | Select-Object -First 1
    if ($Trouve) {
        $DosBoxExe = Join-Path $R $Trouve.DosBox
        $ConfsPath = Join-Path $R $Trouve.Confs
        $DFendRoot = Join-Path $R $Trouve.Root
        break
    }
}

if (-not $DosBoxExe) {
    $AutoDosBox = Get-ChildItem -Path $RootsCandidats -Filter "DOSBox.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($AutoDosBox) {
        $DosBoxExe = $AutoDosBox.FullName
        $DFendRoot = Split-Path (Split-Path $DosBoxExe -Parent) -Parent
        $ConfsPath = Join-Path $DFendRoot "Confs"
    }
}

if (-not $DosBoxExe) {
    $ErrMsg = "DOSBox.exe introuvable dans :`r`n$BaseDir`r`nou`r`n$ParentDir"
    Write-LauncherLog $ErrMsg "ERROR"
    [System.Windows.Forms.MessageBox]::Show($ErrMsg, "Erreur", "OK", "Error")
    exit 1
}

# 1b. Détection portable de 7zz.exe / 7z.exe
$SevenZipExe = @(
    (Join-Path $BaseDir "7zz.exe"),
    (Join-Path $BaseDir "Tools\7zz.exe"),
    (Join-Path $BaseDir "7z.exe"),
    (Join-Path $ParentDir "7zz.exe"),
    (Join-Path $ParentDir "7z.exe")
) | Where-Object { Test-Path $_ } | Select-Object -First 1

function Expand-ArchiveRapide {
    param(
        [Parameter(Mandatory = $true)][string]$ArchivePath,
        [Parameter(Mandatory = $true)][string]$DestDir
    )

    if (Test-Path $DestDir) { Remove-Item -Path $DestDir -Recurse -Force -ErrorAction SilentlyContinue }
    New-Item -ItemType Directory -Path $DestDir -Force | Out-Null

    if ($SevenZipExe) {
        $Threads = [Environment]::ProcessorCount
        $Args7z = @(
            "x", "`"$ArchivePath`"",
            "-o`"$DestDir`"",
            "-mmt=$Threads",
            "-aoa",
            "-y"
        )
        Start-Process -FilePath $SevenZipExe -ArgumentList $Args7z -Wait -NoNewWindow
    } else {
        Expand-Archive -Path $ArchivePath -DestinationPath $DestDir -Force
    }
}

function Get-LogoImage {
    param(
        [string[]]$Candidats,
        [switch]$InverserCouleurs
    )
    foreach ($R in $RootsCandidats) {
        foreach ($Rel in $Candidats) {
            $Full = Join-Path $R $Rel
            if (Test-Path $Full) {
                $Bytes = [System.IO.File]::ReadAllBytes($Full)
                $Stream = New-Object System.IO.MemoryStream(,$Bytes)
                $Img = [System.Drawing.Image]::FromStream($Stream)

                if ($InverserCouleurs) {
                    $Bmp = New-Object System.Drawing.Bitmap($Img.Width, $Img.Height)
                    $G = [System.Drawing.Graphics]::FromImage($Bmp)
                    $ColorMatrix = New-Object System.Drawing.Imaging.ColorMatrix
                    $ColorMatrix.Matrix00 = -1; $ColorMatrix.Matrix11 = -1; $ColorMatrix.Matrix22 = -1
                    $ColorMatrix.Matrix40 = 1;  $ColorMatrix.Matrix41 = 1;  $ColorMatrix.Matrix42 = 1
                    $Attr = New-Object System.Drawing.Imaging.ImageAttributes
                    $Attr.SetColorMatrix($ColorMatrix)
                    $Rect = New-Object System.Drawing.Rectangle(0, 0, $Img.Width, $Img.Height)
                    $G.DrawImage($Img, $Rect, 0, 0, $Img.Width, $Img.Height, [System.Drawing.GraphicsUnit]::Pixel, $Attr)
                    $G.Dispose()
                    $Bmp.MakeTransparent([System.Drawing.Color]::FromArgb(255, 0, 0, 0))
                    return $Bmp
                }
                return $Img
            }
        }
    }
    return $null
}

# Conversion sécurisée de n'importe quel chemin Windows en chemin court DOS 8.3 (sans espaces ni caractères spéciaux)
$Fso = New-Object -ComObject Scripting.FileSystemObject
function Get-DosShortPath {
    param([string]$WinPath)
    try {
        if (Test-Path $WinPath -PathType Container) {
            return $Fso.GetFolder($WinPath).ShortPath
        } elseif (Test-Path $WinPath -PathType Leaf) {
            return $Fso.GetFile($WinPath).ShortPath
        }
    } catch {}
    return $WinPath
}

# Liste tous les exécutables DOS d'un dossier (en ignorant RUNGAME.*)
function Get-AllDosExecutables {
    param([string]$SearchRoot)
    return @(Get-ChildItem -Path $SearchRoot -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Extension -match "^\.(exe|com|bat)$" -and $_.BaseName -notmatch "^rungame$" } |
        Sort-Object { $_.FullName.Split('\').Count }, Name)
}

# Sélection intelligente du meilleur exécutable DOS (évite de copier/renommer les .EXE protégés et garde leurs dépendances intactes)
function Get-BestDosExecutable {
    param([string]$SearchRoot)

    $AllExe = Get-AllDosExecutables -SearchRoot $SearchRoot
    if (-not $AllExe -or $AllExe.Count -eq 0) { return $null }

    # Exclure les utilitaires de configuration, pilotes et aides
    $JeuxExe = $AllExe | Where-Object {
        $_.BaseName -notmatch "^(setup|install|setsound|sndsetup|sound|config|cfg|uninst|uninstall|readme|help|manual|dos4gw|dos32a|cwsdpmi|loadfix|crack|trainer|doc|info|order|catalog|hint)$"
    }

    if (-not $JeuxExe) { $JeuxExe = $AllExe }

    # Priorité : dossier le moins profond, puis .BAT, .COM, .EXE, puis taille du fichier (un vrai jeu est souvent > 5 Ko)
    $Best = $JeuxExe | Sort-Object `
        { $_.FullName.Split('\').Count }, `
        @{ Expression = { switch ($_.Extension.ToLower()) { ".bat" { 1 } ".com" { 2 } ".exe" { 3 } default { 4 } } } }, `
        @{ Expression = { if ($_.Length -ge 4096) { 0 } else { 1 } } }, `
        { $_.Name.Length } | Select-Object -First 1

    return $Best
}

# Indexation des jaquettes / captures d'écran
$ImagesFolder = Join-Path $BaseDir "Images"
if (-not (Test-Path $ImagesFolder)) { New-Item -ItemType Directory -Path $ImagesFolder -Force -ErrorAction SilentlyContinue | Out-Null }

$Global:MediaIndex = @{}
function Build-MediaIndex {
    $Global:MediaIndex.Clear()
    $DirsToScan = @(
        $BaseDir,
        $ImagesFolder,
        (Join-Path $BaseDir "Covers"),
        (Join-Path $BaseDir "Boxart"),
        (Join-Path $BaseDir "Screenshots"),
        (Join-Path $DFendRoot "Capture"),
        (Join-Path $ParentDir "Capture")
    ) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique

    foreach ($D in $DirsToScan) {
        $Imgs = Get-ChildItem -Path $D -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Extension -match "^\.(png|jpg|jpeg|bmp|gif)$" -and $_.Name -notmatch "^(D-Fend Reloaded|MS-DOS|logo-)" }
        foreach ($Img in $Imgs) {
            $CleanKey = ($Img.BaseName -replace "[\s_\-\(\)\[\]\!\.\']", "").ToLower()
            if (-not $Global:MediaIndex.ContainsKey($CleanKey)) {
                $Global:MediaIndex[$CleanKey] = @()
            }
            if ($Global:MediaIndex[$CleanKey] -notcontains $Img.FullName) {
                $Global:MediaIndex[$CleanKey] += $Img.FullName
            }
        }
    }
}

function Get-GameImages {
    param([string]$GameTitle)
    $CleanTitle = ($GameTitle -replace "[\s_\-\(\)\[\]\!\.\']", "").ToLower()
    $NoYearTitle = (($GameTitle -replace "\(\d{4}\)", "") -replace "[\s_\-\(\)\[\]\!\.\']", "").ToLower()

    $Found = @()
    if ($Global:MediaIndex.ContainsKey($CleanTitle)) { $Found += $Global:MediaIndex[$CleanTitle] }
    if ($NoYearTitle -and $NoYearTitle -ne $CleanTitle -and $Global:MediaIndex.ContainsKey($NoYearTitle)) {
        $Found += $Global:MediaIndex[$NoYearTitle]
    }
    return @($Found | Select-Object -Unique)
}

function Load-ImageNoLock {
    param([string]$Path)
    if (-not $Path -or -not (Test-Path $Path)) { return $null }
    try {
        $Bytes = [System.IO.File]::ReadAllBytes($Path)
        $Stream = New-Object System.IO.MemoryStream(,$Bytes)
        return [System.Drawing.Image]::FromStream($Stream)
    } catch { return $null }
}

# Fenêtre modale pour choisir manuellement un exécutable
function Show-ExeSelectorDialog {
    param([string]$GameTitle, [string]$SearchRoot)

    $AllExes = Get-AllDosExecutables -SearchRoot $SearchRoot
    if (-not $AllExes -or $AllExes.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show("Aucun fichier .exe, .com ou .bat trouvé dans ce jeu.", "Aucun exécutable", "OK", "Warning")
        return $null
    }

    $Dlg = New-Object System.Windows.Forms.Form
    $Dlg.Text = "Choisir l'exécutable — $GameTitle"
    $Dlg.Size = New-Object System.Drawing.Size(480, 340)
    $Dlg.StartPosition = "CenterParent"
    $Dlg.FormBorderStyle = "FixedDialog"
    $Dlg.MaximizeBox = $false; $Dlg.MinimizeBox = $false
    $Dlg.BackColor = $ColWindowBg; $Dlg.ForeColor = $ColTextPrimary
    $Dlg.Font = New-Object System.Drawing.Font("Segoe UI", 9.5)

    $LblPrompt = New-Object System.Windows.Forms.Label
    $LblPrompt.Text = "Sélectionne le fichier à exécuter dans DOSBox :"
    $LblPrompt.Location = New-Object System.Drawing.Point(16, 14); $LblPrompt.Size = New-Object System.Drawing.Size(440, 20)
    $LblPrompt.ForeColor = $ColAccent; $LblPrompt.Font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)
    $Dlg.Controls.Add($LblPrompt)

    $ExeList = New-Object System.Windows.Forms.ListBox
    $ExeList.Location = New-Object System.Drawing.Point(16, 42); $ExeList.Size = New-Object System.Drawing.Size(432, 195)
    $ExeList.BackColor = $ColSurfaceBg; $ExeList.ForeColor = $ColTextPrimary; $ExeList.BorderStyle = "FixedSingle"
    $ExeList.Font = New-Object System.Drawing.Font("Consolas", 10)
    $Dlg.Controls.Add($ExeList)

    foreach ($Item in $AllExes) {
        $RelPath = $Item.FullName.Substring($SearchRoot.Length).TrimStart('\')
        [void]$ExeList.Items.Add($RelPath)
    }
    if ($ExeList.Items.Count -gt 0) { $ExeList.SelectedIndex = 0 }

    $BtnOk = New-Object System.Windows.Forms.Button
    $BtnOk.Text = "LANCER CE FICHIER"; $BtnOk.Location = New-Object System.Drawing.Point(16, 250); $BtnOk.Size = New-Object System.Drawing.Size(270, 38)
    $BtnOk.BackColor = $ColAccent; $BtnOk.ForeColor = [System.Drawing.Color]::White; $BtnOk.FlatStyle = "Flat"; $BtnOk.FlatAppearance.BorderSize = 0
    $BtnOk.Font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)
    $BtnOk.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $Dlg.Controls.Add($BtnOk)

    $BtnCancel = New-Object System.Windows.Forms.Button
    $BtnCancel.Text = "Annuler"; $BtnCancel.Location = New-Object System.Drawing.Point(298, 250); $BtnCancel.Size = New-Object System.Drawing.Size(150, 38)
    $BtnCancel.BackColor = $ColInputBg; $BtnCancel.ForeColor = $ColTextPrimary; $BtnCancel.FlatStyle = "Flat"; $BtnCancel.FlatAppearance.BorderColor = $ColBorder
    $BtnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $Dlg.Controls.Add($BtnCancel)

    $ExeList.Add_DoubleClick({ $Dlg.DialogResult = [System.Windows.Forms.DialogResult]::OK; $Dlg.Close() })
    $Dlg.AcceptButton = $BtnOk; $Dlg.CancelButton = $BtnCancel

    if ($Dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK -and $ExeList.SelectedIndex -ge 0) {
        return $AllExes[$ExeList.SelectedIndex]
    }
    return $null
}

# Visionneuse de logs
function Show-LogViewerDialog {
    $LogDlg = New-Object System.Windows.Forms.Form
    $LogDlg.Text = "Journal d'activité (Logs) — $LogFile"
    $LogDlg.Size = New-Object System.Drawing.Size(720, 440)
    $LogDlg.StartPosition = "CenterParent"
    $LogDlg.BackColor = $ColWindowBg; $LogDlg.ForeColor = $ColTextPrimary

    $TxtLog = New-Object System.Windows.Forms.TextBox
    $TxtLog.Multiline = $true; $TxtLog.ReadOnly = $true; $TxtLog.ScrollBars = "Both"; $TxtLog.WordWrap = $false
    $TxtLog.Location = New-Object System.Drawing.Point(14, 14); $TxtLog.Size = New-Object System.Drawing.Size(676, 330)
    $TxtLog.BackColor = $ColSurfaceBg; $TxtLog.ForeColor = [System.Drawing.Color]::FromArgb(216, 180, 254)
    $TxtLog.Font = New-Object System.Drawing.Font("Consolas", 9.5); $TxtLog.BorderStyle = "FixedSingle"
    $TxtLog.Text = if (Test-Path $LogFile) { Get-Content -Path $LogFile -Raw -Encoding UTF8 } else { "Aucun log." }
    $LogDlg.Controls.Add($TxtLog)

    $BtnClearLog = New-Object System.Windows.Forms.Button
    $BtnClearLog.Text = "Vider les logs"; $BtnClearLog.Location = New-Object System.Drawing.Point(14, 355); $BtnClearLog.Size = New-Object System.Drawing.Size(140, 34)
    $BtnClearLog.BackColor = $ColInputBg; $BtnClearLog.ForeColor = $ColTextPrimary; $BtnClearLog.FlatStyle = "Flat"
    $BtnClearLog.Add_Click({ Set-Content -Path $LogFile -Value "" -Encoding UTF8; $TxtLog.Text = "" })
    $LogDlg.Controls.Add($BtnClearLog)

    $BtnCloseLog = New-Object System.Windows.Forms.Button
    $BtnCloseLog.Text = "Fermer"; $BtnCloseLog.Location = New-Object System.Drawing.Point(550, 355); $BtnCloseLog.Size = New-Object System.Drawing.Size(140, 34)
    $BtnCloseLog.BackColor = $ColAccent; $BtnCloseLog.ForeColor = [System.Drawing.Color]::White; $BtnCloseLog.FlatStyle = "Flat"
    $BtnCloseLog.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $LogDlg.Controls.Add($BtnCloseLog)

    $TxtLog.SelectionStart = $TxtLog.Text.Length; $TxtLog.ScrollToCaret()
    [void]$LogDlg.ShowDialog()
}

# 2. Chargement de TOUS les jeux (.prof + .zip/.7z + dossiers)
Build-MediaIndex
$Jeux = @()

if ($ConfsPath -and (Test-Path $ConfsPath)) {
    $FichiersProf = Get-ChildItem -Path $ConfsPath -Filter "*.prof" -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $_.BaseName -notmatch "^(Default|Template|AutoSetup|DOSBox DOS)$" }

    foreach ($Fichier in $FichiersProf) {
        $Data = @{}; $Section = ""
        foreach ($Ligne in (Get-Content -Path $Fichier.FullName -Encoding Default)) {
            if ($Ligne -match "^\[(.+)\]$") { $Section = $Matches[1].Trim() }
            elseif ($Ligne -match "^([^=]+)=(.*)$") { $Data["$Section.$($Matches[1].Trim())"] = $Matches[2].Trim() }
        }
        $NomJeu = if ($Data["ExtraInfo.Name"]) { $Data["ExtraInfo.Name"] } else { $Fichier.BaseName }
        $Jeux += [PSCustomObject]@{
            Type = "PROF"; Nom = $NomJeu; Genre = $Data["ExtraInfo.Genre"]; Annee = $Data["ExtraInfo.Year"]
            Executable = $Data["Extra.Executable"]; Parametres = $Data["Extra.Parameters"]
            Mount0 = $Data["Drives.Mount0"]; Mount1 = $Data["Drives.Mount1"]
            Cycles = $Data["CPU.Cycles"]; Core = $Data["CPU.Core"]; Fullscreen = $Data["SDL.Fullscreen"]
            ArchivePath = $null; FolderPath = $null
        }
    }
}

$DossiersArchives = @(
    $BaseDir,
    (Join-Path $BaseDir "ROMs"),
    (Join-Path $ParentDir "ROMs"),
    (Join-Path $DFendRoot "VirtualHD"),
    (Join-Path $DFendRoot "Games")
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique

$ArchivesVues = @{}
foreach ($DossierArch in $DossiersArchives) {
    $Archives = Get-ChildItem -Path $DossierArch -File -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $_.Extension -match "^\.(zip|7z)$" }

    foreach ($Arch in $Archives) {
        if ($ArchivesVues.ContainsKey($Arch.FullName)) { continue }
        $ArchivesVues[$Arch.FullName] = $true

        $AnneeDetectee = if ($Arch.BaseName -match "\((\d{4})\)") { $Matches[1] } else { "Inconnue" }
        $Jeux += [PSCustomObject]@{
            Type = "ARCHIVE"; Nom = $Arch.BaseName; Genre = "Archive ($($Arch.Extension.ToUpper()))"
            Annee = $AnneeDetectee; Executable = "Détection auto (.exe/.com/.bat)"; Parametres = ""
            Mount0 = $null; Mount1 = $null; Cycles = "auto"; Core = "auto"; Fullscreen = "1"
            ArchivePath = $Arch.FullName; FolderPath = $null
        }
    }
}

$DossiersJeuxCandidats = @(
    $BaseDir,
    (Join-Path $BaseDir "ROMs"),
    (Join-Path $DFendRoot "VirtualHD")
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique

foreach ($RacineDossier in $DossiersJeuxCandidats) {
    $SousDossiers = Get-ChildItem -Path $RacineDossier -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notmatch "^(D-Fend Reloaded|D-FendReloadedPortable|DOSBox|Confs|Tools|Assets|Capture|Language|Video|IconSets|AutoSetup|Images|Covers|Boxart|Screenshots)$" }

    foreach ($Sub in $SousDossiers) {
        $HasExe = Get-BestDosExecutable -SearchRoot $Sub.FullName
        if ($HasExe) {
            $AnneeDetectee = if ($Sub.Name -match "\((\d{4})\)") { $Matches[1] } else { "Inconnue" }
            $Jeux += [PSCustomObject]@{
                Type = "FOLDER"; Nom = $Sub.Name; Genre = "Dossier MS-DOS"; Annee = $AnneeDetectee
                Executable = $HasExe.Name; Parametres = ""; Mount0 = $null; Mount1 = $null
                Cycles = "auto"; Core = "auto"; Fullscreen = "1"; ArchivePath = $null; FolderPath = $Sub.FullName
            }
        }
    }
}

$Jeux = $Jeux | Sort-Object Nom -Unique
Write-LauncherLog "Catalogue chargé : $($Jeux.Count) jeu(x)." "INFO"

# 3. Interface Ultra Dark / Violet Agressif + Smiley Acid + Jaquettes
$SmileyBmp = New-AcidSmileyIcon -Size 64

$Form = New-Object System.Windows.Forms.Form
$Form.Text = "D-Fend Reloaded // MS-DOS ($($Jeux.Count) jeux)"
$Form.Size = New-Object System.Drawing.Size(760, 580)
$Form.StartPosition = "CenterScreen"
$Form.FormBorderStyle = "FixedSingle"
$Form.MaximizeBox = $false
$Form.BackColor = $ColWindowBg
$Form.ForeColor = $ColTextPrimary
$Form.Font = New-Object System.Drawing.Font("Segoe UI", 9.5)
$Form.Icon = [System.Drawing.Icon]::FromHandle($SmileyBmp.GetHicon())

$HeaderPanel = New-Object System.Windows.Forms.Panel
$HeaderPanel.Location = New-Object System.Drawing.Point(0, 0); $HeaderPanel.Size = New-Object System.Drawing.Size(760, 82)
$HeaderPanel.BackColor = $ColHeaderBg
$Form.Controls.Add($HeaderPanel)

$HeaderBorder = New-Object System.Windows.Forms.Panel
$HeaderBorder.Location = New-Object System.Drawing.Point(0, 80); $HeaderBorder.Size = New-Object System.Drawing.Size(760, 2)
$HeaderBorder.BackColor = $ColAccent
$HeaderPanel.Controls.Add($HeaderBorder)

$PicDFend = New-Object System.Windows.Forms.PictureBox
$PicDFend.Location = New-Object System.Drawing.Point(18, 10); $PicDFend.Size = New-Object System.Drawing.Size(240, 60)
$PicDFend.SizeMode = "Zoom"
$PicDFend.Image = Get-LogoImage @("D-Fend Reloaded.png", "Assets\D-Fend Reloaded.png", "logo-dfend.png")
$HeaderPanel.Controls.Add($PicDFend)

$PicSmiley = New-Object System.Windows.Forms.PictureBox
$PicSmiley.Location = New-Object System.Drawing.Point(345, 13); $PicSmiley.Size = New-Object System.Drawing.Size(54, 54)
$PicSmiley.SizeMode = "Zoom"; $PicSmiley.BackColor = [System.Drawing.Color]::Transparent
$PicSmiley.Image = $SmileyBmp
$HeaderPanel.Controls.Add($PicSmiley)

$PicMsDos = New-Object System.Windows.Forms.PictureBox
$PicMsDos.Location = New-Object System.Drawing.Point(565, 14); $PicMsDos.Size = New-Object System.Drawing.Size(160, 52)
$PicMsDos.SizeMode = "Zoom"; $PicMsDos.BackColor = [System.Drawing.Color]::Transparent
$PicMsDos.Image = Get-LogoImage @("MS-DOS.png", "Assets\MS-DOS.png", "logo-msdos.png") -InverserCouleurs
$HeaderPanel.Controls.Add($PicMsDos)

# Barre de recherche
$SearchOuter = New-Object System.Windows.Forms.Panel
$SearchOuter.Location = New-Object System.Drawing.Point(18, 96); $SearchOuter.Size = New-Object System.Drawing.Size(708, 34)
$SearchOuter.BackColor = $ColBorder; $SearchOuter.Padding = New-Object System.Windows.Forms.Padding(1)
$Form.Controls.Add($SearchOuter)

$SearchContainer = New-Object System.Windows.Forms.Panel
$SearchContainer.Dock = "Fill"; $SearchContainer.BackColor = $ColInputBg
$SearchOuter.Controls.Add($SearchContainer)

$LblSearchIcon = New-Object System.Windows.Forms.Label
$LblSearchIcon.Text = "RECHERCHE :"; $LblSearchIcon.Location = New-Object System.Drawing.Point(10, 7); $LblSearchIcon.Size = New-Object System.Drawing.Size(88, 18)
$LblSearchIcon.ForeColor = $ColAccent; $LblSearchIcon.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$SearchContainer.Controls.Add($LblSearchIcon)

$TxtSearch = New-Object System.Windows.Forms.TextBox
$TxtSearch.Location = New-Object System.Drawing.Point(100, 6); $TxtSearch.Size = New-Object System.Drawing.Size(596, 22)
$TxtSearch.BackColor = $ColInputBg; $TxtSearch.ForeColor = $ColTextPrimary; $TxtSearch.BorderStyle = "None"
$TxtSearch.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$SearchContainer.Controls.Add($TxtSearch)

# Liste des jeux
$ListContainer = New-Object System.Windows.Forms.Panel
$ListContainer.Location = New-Object System.Drawing.Point(18, 142); $ListContainer.Size = New-Object System.Drawing.Size(390, 328)
$ListContainer.BackColor = $ColBorder; $ListContainer.Padding = New-Object System.Windows.Forms.Padding(1)
$Form.Controls.Add($ListContainer)

$ListBox = New-Object System.Windows.Forms.ListBox
$ListBox.Dock = "Fill"; $ListBox.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$ListBox.BackColor = $ColSurfaceBg; $ListBox.ForeColor = $ColTextPrimary; $ListBox.BorderStyle = "None"
$ListBox.IntegralHeight = $false
$ListContainer.Controls.Add($ListBox)

# Panneau droit : Jaquette / Capture + Détails
$InfoOuter = New-Object System.Windows.Forms.Panel
$InfoOuter.Location = New-Object System.Drawing.Point(420, 142); $InfoOuter.Size = New-Object System.Drawing.Size(306, 328)
$InfoOuter.BackColor = $ColBorder; $InfoOuter.Padding = New-Object System.Windows.Forms.Padding(1)
$Form.Controls.Add($InfoOuter)

$InfoCard = New-Object System.Windows.Forms.Panel
$InfoCard.Dock = "Fill"; $InfoCard.BackColor = $ColSurfaceBg
$InfoOuter.Controls.Add($InfoCard)

$ArtFrame = New-Object System.Windows.Forms.Panel
$ArtFrame.Location = New-Object System.Drawing.Point(10, 10); $ArtFrame.Size = New-Object System.Drawing.Size(284, 165)
$ArtFrame.BackColor = $ColHeaderBg; $ArtFrame.Padding = New-Object System.Windows.Forms.Padding(1)
$InfoCard.Controls.Add($ArtFrame)

$PicGameArt = New-Object System.Windows.Forms.PictureBox
$PicGameArt.Dock = "Fill"; $PicGameArt.SizeMode = "Zoom"; $PicGameArt.BackColor = $ColHeaderBg
$PicGameArt.Cursor = [System.Windows.Forms.Cursors]::Hand
$ArtFrame.Controls.Add($PicGameArt)

$LblNoArt = New-Object System.Windows.Forms.Label
$LblNoArt.Text = "AUCUN APERÇU`r`n(Cliquez pour ajouter une image)"
$LblNoArt.Dock = "Fill"; $LblNoArt.TextAlign = "MiddleCenter"; $LblNoArt.ForeColor = $ColTextMuted
$LblNoArt.Font = New-Object System.Drawing.Font("Segoe UI", 8.5); $LblNoArt.Cursor = [System.Windows.Forms.Cursors]::Hand
$PicGameArt.Controls.Add($LblNoArt)

$BtnPrevArt = New-Object System.Windows.Forms.Button
$BtnPrevArt.Text = "<"; $BtnPrevArt.Location = New-Object System.Drawing.Point(10, 178); $BtnPrevArt.Size = New-Object System.Drawing.Size(32, 22)
$BtnPrevArt.BackColor = $ColInputBg; $BtnPrevArt.ForeColor = $ColTextPrimary; $BtnPrevArt.FlatStyle = "Flat"; $BtnPrevArt.FlatAppearance.BorderSize = 0
$BtnPrevArt.Visible = $false
$InfoCard.Controls.Add($BtnPrevArt)

$LblArtCount = New-Object System.Windows.Forms.Label
$LblArtCount.Text = ""; $LblArtCount.Location = New-Object System.Drawing.Point(46, 180); $LblArtCount.Size = New-Object System.Drawing.Size(212, 18)
$LblArtCount.TextAlign = "MiddleCenter"; $LblArtCount.ForeColor = $ColTextMuted; $LblArtCount.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$InfoCard.Controls.Add($LblArtCount)

$BtnNextArt = New-Object System.Windows.Forms.Button
$BtnNextArt.Text = ">"; $BtnNextArt.Location = New-Object System.Drawing.Point(262, 178); $BtnNextArt.Size = New-Object System.Drawing.Size(32, 22)
$BtnNextArt.BackColor = $ColInputBg; $BtnNextArt.ForeColor = $ColTextPrimary; $BtnNextArt.FlatStyle = "Flat"; $BtnNextArt.FlatAppearance.BorderSize = 0
$BtnNextArt.Visible = $false
$InfoCard.Controls.Add($BtnNextArt)

$LblInfo = New-Object System.Windows.Forms.Label
$LblInfo.Location = New-Object System.Drawing.Point(12, 204); $LblInfo.Size = New-Object System.Drawing.Size(282, 116)
$LblInfo.Font = New-Object System.Drawing.Font("Segoe UI", 9); $LblInfo.ForeColor = $ColTextPrimary
$LblInfo.Text = "Sélectionne un jeu dans la liste."
$InfoCard.Controls.Add($LblInfo)

$Global:CurrentGameImages = @()
$Global:CurrentImageIdx = 0

function Update-GameArtDisplay {
    if ($Global:CurrentGameImages.Count -gt 0) {
        $ImgPath = $Global:CurrentGameImages[$Global:CurrentImageIdx]
        if ($PicGameArt.Image) { $PicGameArt.Image.Dispose() }
        $PicGameArt.Image = Load-ImageNoLock -Path $ImgPath
        $LblNoArt.Visible = $false
        $HasMultiple = ($Global:CurrentGameImages.Count -gt 1)
        $BtnPrevArt.Visible = $HasMultiple
        $BtnNextArt.Visible = $HasMultiple
        $LblArtCount.Text = "Image $($Global:CurrentImageIdx + 1) / $($Global:CurrentGameImages.Count)"
    } else {
        if ($PicGameArt.Image) { $PicGameArt.Image.Dispose(); $PicGameArt.Image = $null }
        $LblNoArt.Visible = $true
        $BtnPrevArt.Visible = $false
        $BtnNextArt.Visible = $false
        $LblArtCount.Text = ""
    }
}

function Add-ArtForSelectedGame {
    if ($ListBox.SelectedIndex -lt 0) { return }
    $J = $Global:JeuxFiltres[$ListBox.SelectedIndex]
    $Ofd = New-Object System.Windows.Forms.OpenFileDialog
    $Ofd.Title = "Choisir une jaquette ou capture d'écran pour $($J.Nom)"
    $Ofd.Filter = "Images (*.png;*.jpg;*.jpeg;*.bmp;*.gif)|*.png;*.jpg;*.jpeg;*.bmp;*.gif"
    if ($Ofd.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $Ext = [System.IO.Path]::GetExtension($Ofd.FileName)
        $SafeBase = $J.Nom -replace '[\\/:*?"<>|]', '_'
        $DestPath = Join-Path $ImagesFolder "$SafeBase$Ext"
        $Suffix = 1
        while (Test-Path $DestPath) {
            $DestPath = Join-Path $ImagesFolder "$SafeBase`_$Suffix$Ext"
            $Suffix++
        }
        Copy-Item -Path $Ofd.FileName -Destination $DestPath -Force
        Build-MediaIndex
        $Global:CurrentGameImages = Get-GameImages -GameTitle $J.Nom
        $Global:CurrentImageIdx = [Math]::Max(0, $Global:CurrentGameImages.Count - 1)
        Update-GameArtDisplay
    }
}

$BtnPrevArt.Add_Click({
    if ($Global:CurrentGameImages.Count -gt 1) {
        $Global:CurrentImageIdx = ($Global:CurrentImageIdx - 1 + $Global:CurrentGameImages.Count) % $Global:CurrentGameImages.Count
        Update-GameArtDisplay
    }
})
$BtnNextArt.Add_Click({
    if ($Global:CurrentGameImages.Count -gt 1) {
        $Global:CurrentImageIdx = ($Global:CurrentImageIdx + 1) % $Global:CurrentGameImages.Count
        Update-GameArtDisplay
    }
})
$LblNoArt.Add_Click({ Add-ArtForSelectedGame })
$PicGameArt.Add_Click({ if ($Global:CurrentGameImages.Count -eq 0) { Add-ArtForSelectedGame } })

# Menu contextuel clic droit
$ContextMenu = New-Object System.Windows.Forms.ContextMenuStrip
$ContextMenu.BackColor = $ColSurfaceBg; $ContextMenu.ForeColor = $ColTextPrimary

$MenuItemRunAuto = New-Object System.Windows.Forms.ToolStripMenuItem("Lancer automatiquement")
$MenuItemRunAuto.Add_Click({ Start-JeuSelectionne -ManualSelect $false })
[void]$ContextMenu.Items.Add($MenuItemRunAuto)

$MenuItemChooseExe = New-Object System.Windows.Forms.ToolStripMenuItem("Choisir l'exécutable (.exe / .com / .bat)...")
$MenuItemChooseExe.Add_Click({ Start-JeuSelectionne -ManualSelect $true })
[void]$ContextMenu.Items.Add($MenuItemChooseExe)

$MenuItemAddArt = New-Object System.Windows.Forms.ToolStripMenuItem("Associer une jaquette / capture d'écran...")
$MenuItemAddArt.Add_Click({ Add-ArtForSelectedGame })
[void]$ContextMenu.Items.Add($MenuItemAddArt)

[void]$ContextMenu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))

$MenuItemViewLog = New-Object System.Windows.Forms.ToolStripMenuItem("Afficher les logs...")
$MenuItemViewLog.Add_Click({ Show-LogViewerDialog })
[void]$ContextMenu.Items.Add($MenuItemViewLog)

$ListBox.ContextMenuStrip = $ContextMenu
$ListBox.Add_MouseDown({
    param($sender, $e)
    if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Right) {
        $Index = $ListBox.IndexFromPoint($e.Location)
        if ($Index -ge 0) { $ListBox.SelectedIndex = $Index }
    }
})

# Boutons en bas
$BtnPlay = New-Object System.Windows.Forms.Button
$BtnPlay.Text = "JOUER"
$BtnPlay.Location = New-Object System.Drawing.Point(18, 484); $BtnPlay.Size = New-Object System.Drawing.Size(446, 44)
$BtnPlay.Font = New-Object System.Drawing.Font("Segoe UI", 11.5, [System.Drawing.FontStyle]::Bold)
$BtnPlay.BackColor = $ColAccent; $BtnPlay.ForeColor = [System.Drawing.Color]::White
$BtnPlay.FlatStyle = "Flat"; $BtnPlay.FlatAppearance.BorderSize = 1
$BtnPlay.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(167, 139, 250)
$BtnPlay.Cursor = [System.Windows.Forms.Cursors]::Hand
$BtnPlay.Add_MouseEnter({ if ($BtnPlay.Enabled) { $BtnPlay.BackColor = $ColAccentHover } })
$BtnPlay.Add_MouseLeave({ if ($BtnPlay.Enabled) { $BtnPlay.BackColor = $ColAccent } })
$Form.Controls.Add($BtnPlay)

$BtnChooseExe = New-Object System.Windows.Forms.Button
$BtnChooseExe.Text = "CHOISIR .EXE"
$BtnChooseExe.Location = New-Object System.Drawing.Point(474, 484); $BtnChooseExe.Size = New-Object System.Drawing.Size(154, 44)
$BtnChooseExe.Font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)
$BtnChooseExe.BackColor = $ColInputBg; $BtnChooseExe.ForeColor = $ColTextPrimary
$BtnChooseExe.FlatStyle = "Flat"; $BtnChooseExe.FlatAppearance.BorderSize = 1; $BtnChooseExe.FlatAppearance.BorderColor = $ColBorder
$BtnChooseExe.Cursor = [System.Windows.Forms.Cursors]::Hand
$Form.Controls.Add($BtnChooseExe)

$BtnLogs = New-Object System.Windows.Forms.Button
$BtnLogs.Text = "LOGS"
$BtnLogs.Location = New-Object System.Drawing.Point(638, 484); $BtnLogs.Size = New-Object System.Drawing.Size(88, 44)
$BtnLogs.Font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)
$BtnLogs.BackColor = $ColInputBg; $BtnLogs.ForeColor = $ColAccent
$BtnLogs.FlatStyle = "Flat"; $BtnLogs.FlatAppearance.BorderSize = 1; $BtnLogs.FlatAppearance.BorderColor = $ColBorder
$BtnLogs.Cursor = [System.Windows.Forms.Cursors]::Hand
$Form.Controls.Add($BtnLogs)

$Global:JeuxFiltres = @()
function Update-Liste {
    param([string]$Filtre = "")
    $ListBox.Items.Clear()
    $Global:JeuxFiltres = $Jeux | Where-Object { $_.Nom -like "*$Filtre*" }
    foreach ($J in $Global:JeuxFiltres) { [void]$ListBox.Items.Add("  $($J.Nom)") }
    if ($ListBox.Items.Count -gt 0) { $ListBox.SelectedIndex = 0 }
}

# Lancement universel : utilise le vrai chemin court DOS 8.3 (ShortPath) SANS JAMAIS copier ni renommer le fichier .EXE !
# Ainsi, les jeux protégés ou qui vérifient leur propre nom (ex: ALIEN.EXE, DOOM.EXE, etc.) fonctionnent à 100% !
function Invoke-DosBoxUniversal {
    param(
        [string]$GameTitle,
        [string]$GameRootFolder,
        [string]$ExeFullPath,
        [string]$Parameters = "",
        [string]$ExtraMountsAndCpu = ""
    )

    if (-not (Test-Path "C:\DOS_TMP")) { New-Item -ItemType Directory -Path "C:\DOS_TMP" -Force | Out-Null }

    # Récupère le vrai chemin court Windows 8.3 (ex: "Airball (1987).exe" -> "AIRBAL~1.EXE") sans toucher au fichier
    $ShortRoot = Get-DosShortPath -WinPath $GameRootFolder
    $ShortExe  = Get-DosShortPath -WinPath $ExeFullPath

    $ExeItem   = Get-Item -Path $ExeFullPath
    $ExeDir    = $ExeItem.DirectoryName
    $ShortExeFileName = Split-Path $ShortExe -Leaf

    # Calcul du sous-dossier relatif en noms courts DOS 8.3
    $RelSubDir = ""
    if ($ExeDir.Length -gt $GameRootFolder.Length -and $ExeDir.StartsWith($GameRootFolder, [System.StringComparison]::OrdinalIgnoreCase)) {
        $ShortDir = Get-DosShortPath -WinPath $ExeDir
        if ($ShortDir.Length -gt $ShortRoot.Length) {
            $RelSubDir = $ShortDir.Substring($ShortRoot.Length).TrimStart('\')
        }
    }

    $CmdRun = if ($Parameters) { "$ShortExeFileName $Parameters" } else { $ShortExeFileName }

    Write-LauncherLog "Lancement '$GameTitle' | Mount C: '$ShortRoot' | SubDir: '$RelSubDir' | Exe réel: '$($ExeItem.Name)' -> DOS 8.3: '$CmdRun'" "LAUNCH"

    $TempConf = "C:\DOS_TMP\run.conf"
    $Lignes = @(
        "[sdl]",
        "fullscreen=true",
        "fulldouble=false",
        "fullresolution=desktop",
        "output=surface",
        "",
        "[dosbox]",
        "machine=svga_s3",
        "memsize=32",
        "",
        "[cpu]",
        "core=auto",
        "cputype=auto",
        "cycles=auto",
        "",
        "[autoexec]",
        "@echo off",
        "mount c `"$ShortRoot`""
    )

    if ($ExtraMountsAndCpu) { $Lignes += $ExtraMountsAndCpu }

    $Lignes += "c:"
    if ($RelSubDir) {
        foreach ($Part in ($RelSubDir -split '\\')) {
            if ($Part) { $Lignes += "cd $Part" }
        }
    }
    $Lignes += $CmdRun
    $Lignes += "if errorlevel 1 echo."
    $Lignes += "echo."

    $Lignes | Set-Content -Path $TempConf -Encoding ASCII
    Start-Process -FilePath $DosBoxExe -ArgumentList @("-noconsole", "-fullscreen", "-conf", $TempConf) -WorkingDirectory (Split-Path $DosBoxExe)
}

function Start-JeuSelectionne {
    param([bool]$ManualSelect = $false)

    if ($ListBox.SelectedIndex -lt 0) { return }
    $Jeu = $Global:JeuxFiltres[$ListBox.SelectedIndex]

    Stop-Process -Name "DOSBox" -Force -ErrorAction SilentlyContinue

    if ($Jeu.Type -eq "ARCHIVE") {
        $BtnPlay.Enabled = $false; $BtnChooseExe.Enabled = $false
        $BtnPlay.BackColor = $ColInputBg; $BtnPlay.Text = "EXTRACTION EN COURS..."
        [System.Windows.Forms.Application]::DoEvents()

        $CacheDir = "C:\DOS_TMP\GAME"
        Expand-ArchiveRapide -ArchivePath $Jeu.ArchivePath -DestDir $CacheDir

        $BtnPlay.Text = "JOUER"; $BtnPlay.BackColor = $ColAccent
        $BtnPlay.Enabled = $true; $BtnChooseExe.Enabled = $true

        $RacineMontage = $CacheDir
        $TopItems = Get-ChildItem -Path $CacheDir
        if ($TopItems.Count -eq 1 -and $TopItems[0].PSIsContainer) {
            $RacineMontage = $TopItems[0].FullName
        }

        $ExeTrouve = if ($ManualSelect) {
            Show-ExeSelectorDialog -GameTitle $Jeu.Nom -SearchRoot $RacineMontage
        } else {
            Get-BestDosExecutable -SearchRoot $RacineMontage
        }

        if (-not $ExeTrouve) {
            if (-not $ManualSelect) {
                [System.Windows.Forms.MessageBox]::Show("Aucun exécutable DOS (.exe, .com, .bat) trouvé dans l'archive.`r`nUtilisez « CHOISIR .EXE ».", "Erreur", "OK", "Warning")
            }
            return
        }

        Invoke-DosBoxUniversal -GameTitle $Jeu.Nom -GameRootFolder $RacineMontage -ExeFullPath $ExeTrouve.FullName
        return
    }

    if ($Jeu.Type -eq "FOLDER") {
        $ExeTrouve = if ($ManualSelect) {
            Show-ExeSelectorDialog -GameTitle $Jeu.Nom -SearchRoot $Jeu.FolderPath
        } else {
            Get-BestDosExecutable -SearchRoot $Jeu.FolderPath
        }

        if (-not $ExeTrouve) { return }
        Invoke-DosBoxUniversal -GameTitle $Jeu.Nom -GameRootFolder $Jeu.FolderPath -ExeFullPath $ExeTrouve.FullName
        return
    }

    # Profil D-Fend (.prof)
    $PartiesMount = $Jeu.Mount0 -split ";"
    $CheminRelatifC = $PartiesMount[0] -replace "^\.\\", ""
    $CheminCompletC = Join-Path $DFendRoot $CheminRelatifC

    $ExeBrut = $Jeu.Executable -replace "^[A-Za-z]:\\", ""
    $CheminExeComplet = Join-Path $CheminCompletC $ExeBrut

    $ExtraCmds = @()
    if ($Jeu.Mount1) {
        $PartiesCD = $Jeu.Mount1 -split ";"
        $CheminCD = Join-Path $DFendRoot ($PartiesCD[0] -replace "^\.\\", "")
        if ($PartiesCD[1] -eq "cdromImage") {
            $ExtraCmds += "imgmount d `"$CheminCD`" -t iso"
        } elseif ($PartiesCD[1] -eq "cdrom") {
            $ExtraCmds += "mount d `"$CheminCD`" -t cdrom"
        }
    }
    if ($Jeu.Core)   { $ExtraCmds += "core=$($Jeu.Core)" }
    if ($Jeu.Cycles) { $ExtraCmds += "cycles=$($Jeu.Cycles)" }

    if ($ManualSelect) {
        $ExeTrouve = Show-ExeSelectorDialog -GameTitle $Jeu.Nom -SearchRoot $CheminCompletC
        if ($ExeTrouve) {
            Invoke-DosBoxUniversal -GameTitle $Jeu.Nom -GameRootFolder $CheminCompletC -ExeFullPath $ExeTrouve.FullName -Parameters $Jeu.Parametres -ExtraMountsAndCpu ($ExtraCmds -join "`r`n")
        }
        return
    }

    if (Test-Path $CheminExeComplet) {
        Invoke-DosBoxUniversal -GameTitle $Jeu.Nom -GameRootFolder $CheminCompletC -ExeFullPath $CheminExeComplet -Parameters $Jeu.Parametres -ExtraMountsAndCpu ($ExtraCmds -join "`r`n")
    } else {
        $ExeTrouve = Get-BestDosExecutable -SearchRoot $CheminCompletC
        if ($ExeTrouve) {
            Invoke-DosBoxUniversal -GameTitle $Jeu.Nom -GameRootFolder $CheminCompletC -ExeFullPath $ExeTrouve.FullName -Parameters $Jeu.Parametres -ExtraMountsAndCpu ($ExtraCmds -join "`r`n")
        }
    }
}

# Événements UI
$TxtSearch.Add_TextChanged({ Update-Liste -Filtre $TxtSearch.Text })

$ListBox.Add_SelectedIndexChanged({
    if ($ListBox.SelectedIndex -ge 0) {
        $J = $Global:JeuxFiltres[$ListBox.SelectedIndex]
        $Mode7z = if ($SevenZipExe) { "7zz Multithread" } else { "Windows natif" }
        $LblInfo.Text = "Titre : $($J.Nom)`r`n" +
                        "Genre : $($J.Genre)`r`n" +
                        "Année : $($J.Annee)`r`n" +
                        "Exécutable : $($J.Executable)`r`n" +
                        "CPU : $($J.Core) ($($J.Cycles)) | $Mode7z"

        $Global:CurrentGameImages = Get-GameImages -GameTitle $J.Nom
        $Global:CurrentImageIdx = 0
        Update-GameArtDisplay
    }
})

$ListBox.Add_DoubleClick({ Start-JeuSelectionne -ManualSelect $false })
$BtnPlay.Add_Click({ Start-JeuSelectionne -ManualSelect $false })
$BtnChooseExe.Add_Click({ Start-JeuSelectionne -ManualSelect $true })
$BtnLogs.Add_Click({ Show-LogViewerDialog })

Update-Liste
[void]$Form.ShowDialog()
