# Queima os letterings no corte, cola a vinheta da marca e confere o resultado.
# Uso: finalizar.ps1 -Corte <previas\X-corte.mp4> -Letterings <arquivo.ass> -Marca HomeFit [-SemVinheta] [-Saida arquivo.mp4]
param([Parameter(Mandatory)][string]$Corte, [string]$Letterings, [Parameter(Mandatory)][string]$Marca, [switch]$SemVinheta, [string]$Saida)
. "$PSScriptRoot\comum.ps1"; $null = Find-Ffmpeg
$m = Get-Marca $Marca
$Corte = (Resolve-Path $Corte).Path
$base = [IO.Path]::GetFileNameWithoutExtension($Corte) -replace '-corte$',''
if (-not $Saida) { $Saida = Join-Path $Global:PastaEditor "previas\$base-final.mp4" }
$nome = [IO.Path]::GetFileNameWithoutExtension($Saida)
$t = Join-Path $Global:PastaEditor "_tecnico\$base"; New-Item -ItemType Directory -Force $t | Out-Null

if ($Letterings -and -not (Test-Path $Letterings)) { throw "Arquivo de letterings não encontrado: $Letterings (rode letterings.ps1 antes)" }
$vp = & ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 $Corte
$W, $H = ($vp | Select-Object -First 1) -split ','
$sub = if ($Letterings) { "subtitles='$(ConvertTo-FiltroCaminho (Resolve-Path $Letterings).Path)':fontsdir='$(ConvertTo-FiltroCaminho (Join-Path $m.pasta 'fontes'))'," } else { '' }
$vin = if (-not $SemVinheta -and $m.vinheta) { Join-Path $m.pasta $m.vinheta } else { $null }

if ($vin -and (Test-Path $vin)) {
  $dvin = Get-Duracao $vin 'v'
  $temAudioVin = [bool](& ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 $vin)
  $aVin = if ($temAudioVin) { "[1:a]aformat=sample_rates=48000:channel_layouts=stereo[a1]" } else { "[2:a]aformat=sample_rates=48000:channel_layouts=stereo[a1]" }
  Invoke-Ffmpeg -i $Corte -i $vin -f lavfi -t (N $dvin) -i "anullsrc=r=48000:cl=stereo" -filter_complex "[0:v]${sub}setsar=1,format=yuv420p[v0];[1:v]fps=25,scale=${W}:${H}:force_original_aspect_ratio=decrease,pad=${W}:${H}:(ow-iw)/2:(oh-ih)/2,setsar=1,format=yuv420p[v1];[0:a]aformat=sample_rates=48000:channel_layouts=stereo[a0];$aVin;[v0][a0][v1][a1]concat=n=2:v=1:a=1[v][a]" -map "[v]" -map "[a]" '-c:v' libx264 -preset slow -crf 18 '-c:a' aac '-b:a' 192k -movflags +faststart $Saida
} else {
  Invoke-Ffmpeg -i $Corte -vf "${sub}setsar=1,format=yuv420p" '-c:v' libx264 -preset slow -crf 18 '-c:a' copy -movflags +faststart $Saida
}

$dv = Get-Duracao $Saida 'v'; $da = Get-Duracao $Saida 'a'; $lufs = Get-Loudness $Saida
$fps = N ([math]::Min([double]1, 12 / $dv)) 3
Invoke-Ffmpeg -i $Saida -vf "fps=$fps,scale=270:-2,drawtext=fontfile='C\:/Windows/Fonts/arial.ttf':text='%{pts\:hms}':x=4:y=4:fontsize=16:fontcolor=yellow:box=1:boxcolor=black,tile=6x2" '-frames:v' 1 -update 1 '-q:v' 4 "$t\$nome-quadros.jpg"
"== Final: $Saida =="
"Imagem $(N $dv 2) s | som $(N $da 2) s | volume $lufs LUFS | vinheta: $(if ($vin) { 'sim' } else { 'não' })"
"Folha de quadros para conferir: $t\$nome-quadros.jpg"
