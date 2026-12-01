# Verifica (padrão) ou instala (-Instalar) as ferramentas do editor e cria a pasta de trabalho.
# Fontes oficiais: FFmpeg via winget (Gyan.FFmpeg); whisper.cpp do GitHub ggml-org/whisper.cpp (release whisper-bin-x64.zip);
# modelo ggml-small.bin do Hugging Face (ggerganov/whisper.cpp).
param([switch]$Instalar)
. "$PSScriptRoot\comum.ps1"
$ErrorActionPreference = 'Continue'

function Show-Estado {
  $ff = Find-Ffmpeg; $wh = Find-Whisper; $mo = Find-Modelo
  $node = Get-Command node -ErrorAction SilentlyContinue
  [pscustomobject]@{
    ffmpeg = if ($ff) { (& ffmpeg -version | Select-Object -First 1) } else { 'FALTA' }
    whisper_cli = if ($wh) { $wh } else { 'FALTA' }
    modelo = if ($mo) { $mo } else { 'FALTA' }
    node = if ($node) { (& node --version) } else { 'nao encontrado (opcional)' }
    pasta_editor = if (Test-Path $Global:PastaEditor) { $Global:PastaEditor } else { "FALTA ($Global:PastaEditor)" }
  } | Format-List | Out-String
}

if (-not $Instalar) { "== Estado do editor =="; Show-Estado; return }

if (-not (Find-Ffmpeg)) {
  "Instalando FFmpeg (winget Gyan.FFmpeg)..."
  winget install --id Gyan.FFmpeg -e --accept-source-agreements --accept-package-agreements --silent
}

if (-not (Find-Whisper)) {
  "Baixando whisper.cpp (release oficial do GitHub)..."
  $rel = Invoke-RestMethod 'https://api.github.com/repos/ggml-org/whisper.cpp/releases/latest' -Headers @{ 'User-Agent' = 'editor-video-setup' }
  $asset = $rel.assets | Where-Object { $_.name -eq 'whisper-bin-x64.zip' } | Select-Object -First 1
  if (-not $asset) { throw "Não achei whisper-bin-x64.zip na release $($rel.tag_name)" }
  $zip = Join-Path $env:TEMP 'whisper-bin-x64.zip'
  Invoke-WebRequest $asset.browser_download_url -OutFile $zip -UseBasicParsing
  $tmp = Join-Path $env:TEMP 'whisper-extrair'; if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
  Expand-Archive $zip $tmp -Force
  $exe = Get-ChildItem $tmp -Recurse -Filter whisper-cli.exe | Select-Object -First 1
  New-Item -ItemType Directory -Force $Global:WhisperPasta | Out-Null
  Copy-Item "$($exe.DirectoryName)\*" $Global:WhisperPasta -Recurse -Force
  Remove-Item $zip, $tmp -Recurse -Force
  "whisper.cpp $($rel.tag_name) instalado em $Global:WhisperPasta"
}

if (-not (Find-Modelo)) {
  "Baixando modelo ggml-small.bin (~466 MB, Hugging Face)..."
  $md = Join-Path $Global:WhisperPasta 'models'; New-Item -ItemType Directory -Force $md | Out-Null
  $ProgressPreference = 'SilentlyContinue'
  Invoke-WebRequest 'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small.bin' -OutFile "$md\ggml-small.bin" -UseBasicParsing
}

foreach ($d in 'originais','previas','final','_tecnico','marcas') { New-Item -ItemType Directory -Force (Join-Path $Global:PastaEditor $d) | Out-Null }
$leia = Join-Path $Global:PastaEditor 'LEIA-ME.txt'
if (-not (Test-Path $leia)) {
@"
Pasta de trabalho do editor de vídeo.
- originais\  coloque aqui os vídeos brutos (nunca são alterados)
- previas\    versões para aprovar
- final\      versões aprovadas
- _tecnico\   arquivos de trabalho (transcrições, listas de corte, letterings)
- marcas\     (opcional) marcas locais que ainda não estão no plugin

Para editar, abra o Claude Code nesta pasta e use: /editor-video:editar
"@ | Set-Content -Encoding UTF8 $leia
}

"== Pronto =="; Show-Estado
