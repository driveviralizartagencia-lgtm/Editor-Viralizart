# Funções compartilhadas pelos scripts do editor de vídeo. Use com: . "$PSScriptRoot\comum.ps1"
# 'Continue' de propósito: no PowerShell 5.1, ler o stderr do ffmpeg/whisper com 'Stop' vira erro falso. Falhas reais são checadas por $LASTEXITCODE.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$Global:PluginRaiz = Split-Path $PSScriptRoot -Parent
$Global:PastaEditor = if ($env:EDITOR_VIDEO_PASTA) { $env:EDITOR_VIDEO_PASTA } else { Join-Path $env:USERPROFILE 'meu-editor' }
$Global:WhisperPasta = Join-Path $env:LOCALAPPDATA 'Programs\whisper.cpp'

function Find-Ffmpeg {
  $c = Get-Command ffmpeg -ErrorAction SilentlyContinue
  if ($c) { return $c.Source }
  $w = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter ffmpeg.exe -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($w) { $env:PATH = "$($w.DirectoryName);$env:PATH"; return $w.FullName }
  return $null
}

function Find-Whisper {
  $c = Get-Command whisper-cli -ErrorAction SilentlyContinue
  if ($c) { return $c.Source }
  $f = Get-ChildItem $Global:WhisperPasta -Recurse -Filter whisper-cli.exe -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($f) { return $f.FullName }
  return $null
}

function Find-Modelo {
  $f = Get-ChildItem $Global:WhisperPasta -Recurse -Filter 'ggml-small*.bin' -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($f) { return $f.FullName }
  return $null
}

function Assert-Ferramentas {
  $script:FFMPEG = Find-Ffmpeg; $script:WHISPER = Find-Whisper; $script:MODELO = Find-Modelo
  $faltam = @()
  if (-not $script:FFMPEG) { $faltam += 'ffmpeg' }
  if (-not $script:WHISPER) { $faltam += 'whisper-cli' }
  if (-not $script:MODELO) { $faltam += 'modelo whisper (ggml-small.bin)' }
  if ($faltam.Count) { throw "Faltam ferramentas: $($faltam -join ', '). Rode a skill /editor-video:configurar." }
}

function Get-Marca([string]$Nome) {
  $locais = @((Join-Path $Global:PastaEditor "marcas\$Nome"), (Join-Path $Global:PluginRaiz "marcas\$Nome"))
  foreach ($d in $locais) { if (Test-Path "$d\marca.json") {
    $m = Get-Content "$d\marca.json" -Raw -Encoding UTF8 | ConvertFrom-Json
    $m | Add-Member -NotePropertyName pasta -NotePropertyValue $d -Force
    return $m } }
  $disp = @(Get-ChildItem (Join-Path $Global:PluginRaiz 'marcas') -Directory | Where-Object Name -notlike '_*' | Select-Object -ExpandProperty Name)
  throw "Marca '$Nome' não encontrada. Disponíveis: $($disp -join ', ')"
}

function Get-CorVideo($Marca) {
  $n = if ($Marca -and $Marca.cor_video) { $Marca.cor_video } else { 'cor-fitclub' }
  $f = Join-Path $Global:PluginRaiz "estilo\cores\$n.txt"
  if ($Marca) { $l = Join-Path $Marca.pasta "$n.txt"; if (Test-Path $l) { $f = $l } }
  (Get-Content $f -Raw).Trim()
}

# caminho para usar dentro de filtros do ffmpeg (C\:/pasta/arquivo)
function ConvertTo-FiltroCaminho([string]$p) { ($p -replace '\\','/') -replace ':', '\:' }

# cor #RRGGBB -> &H00BBGGRR& (formato ASS)
function ConvertTo-CorAss([string]$hex) { $h = $hex.TrimStart('#'); "&H00{0}{1}{2}&" -f $h.Substring(4,2), $h.Substring(2,2), $h.Substring(0,2) }

function Format-TempoAss([double]$s) {
  $ts = [TimeSpan]::FromMilliseconds([math]::Round([math]::Max([double]0, $s) * 1000))
  "{0}:{1:00}:{2:00}.{3:00}" -f $ts.Hours, $ts.Minutes, $ts.Seconds, [math]::Floor($ts.Milliseconds / 10)
}

function Get-Duracao([string]$arq, [string]$tipo = 'v') {
  $d = & ffprobe -v error -select_streams "${tipo}:0" -show_entries stream=duration -of csv=p=0 $arq
  if (-not $d -or $d -eq 'N/A') { $d = & ffprobe -v error -show_entries format=duration -of csv=p=0 $arq }
  [double]::Parse(($d | Select-Object -First 1), [Globalization.CultureInfo]::InvariantCulture)
}

function Get-Loudness([string]$arq) {
  $o = & ffmpeg -hide_banner -i $arq -af ebur128 -f null - 2>&1 | Out-String
  $m = [regex]::Matches($o, 'I:\s+(-?[\d\.]+) LUFS'); if ($m.Count) { [double]::Parse($m[$m.Count-1].Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture) } else { $null }
}

function Get-Pausas([string]$arq, [double]$min = 0.25, [string]$ruido = '-35dB') {
  $o = & ffmpeg -hide_banner -i $arq -af "silencedetect=noise=${ruido}:d=$min" -f null - 2>&1 | Out-String
  $ini = [regex]::Matches($o, 'silence_start: (-?[\d\.]+)') | ForEach-Object { [double]::Parse($_.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture) }
  $fim = [regex]::Matches($o, 'silence_end: ([\d\.]+)') | ForEach-Object { [double]::Parse($_.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture) }
  $r = @(); for ($i = 0; $i -lt @($ini).Count; $i++) { $e = if ($i -lt @($fim).Count) { @($fim)[$i] } else { $null }; $r += [pscustomobject]@{ inicio = [math]::Round(@($ini)[$i],3); fim = if ($null -ne $e) { [math]::Round($e,3) } else { $null } } }
  $r
}

function Invoke-Ffmpeg { & ffmpeg -hide_banner -loglevel error -y @args; if ($LASTEXITCODE) { throw "ffmpeg falhou ($LASTEXITCODE): ffmpeg $($args -join ' ')" } }

$Global:Inv = [Globalization.CultureInfo]::InvariantCulture
function N([double]$x, [int]$d = 3) { [math]::Round($x, $d).ToString($Global:Inv) }
