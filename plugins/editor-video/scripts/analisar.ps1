# Analisa um vídeo bruto: transcreve, mede pausas, mede a imagem e propõe os trechos de fala.
# Uso: analisar.ps1 -Video <arquivo> [-SemTrechos]
# Saída em <pasta-editor>\_tecnico\<nome>\ : analise.json, palavras.csv, frases.srt, trechos.txt, quadros_XX.jpg
param([Parameter(Mandatory)][string]$Video, [switch]$SemTrechos, [double]$PausaMin = 0.25, [double]$Respiro = 0.08)
. "$PSScriptRoot\comum.ps1"; Assert-Ferramentas
$Video = (Resolve-Path $Video).Path
$nome = [IO.Path]::GetFileNameWithoutExtension($Video)
$t = Join-Path $Global:PastaEditor "_tecnico\$nome"; New-Item -ItemType Directory -Force $t | Out-Null

# 1. dados do arquivo
$pj = & ffprobe -v error -show_entries "format=duration:stream=index,codec_type,width,height,r_frame_rate:stream_side_data=rotation" -of json $Video | Out-String | ConvertFrom-Json
$vs = $pj.streams | Where-Object codec_type -eq 'video' | Select-Object -First 1
$rot = 0; if ($vs.side_data_list) { $r = $vs.side_data_list | Where-Object { $null -ne $_.rotation } | Select-Object -First 1; if ($r) { $rot = [int]$r.rotation } }
$w = [int]$vs.width; $h = [int]$vs.height; if ([math]::Abs($rot) -eq 90) { $w, $h = $h, $w }
$dur = [double]::Parse($pj.format.duration, $Global:Inv)
$temAudio = [bool]($pj.streams | Where-Object codec_type -eq 'audio')
if (-not $temAudio) { throw "O vídeo não tem áudio." }

# 2. áudio e transcrição
$wav = "$t\audio16k.wav"
Invoke-Ffmpeg -i $Video -map 0:a:0 -af "pan=mono|c0=c0" -ar 16000 $wav
& $script:WHISPER -m $script:MODELO -l pt -f $wav -osrt -of "$t\frases" -np 2>$null | Out-Null
& $script:WHISPER -m $script:MODELO -l pt -f $wav -ml 1 -sow -ocsv -of "$t\palavras" -np 2>$null | Out-Null

# 3. pausas e trechos de fala
$pausas = @(Get-Pausas $wav $PausaMin)
$fala = @(); $cur = 0.0
foreach ($p in $pausas) { if ($p.inicio -gt $cur + 0.05) { $fala += ,@($cur, $p.inicio) }; $cur = if ($null -ne $p.fim) { $p.fim } else { $dur } }
if ($cur -lt $dur - 0.05) { $fala += ,@($cur, $dur) }
$trechos = @(); $i = 1
foreach ($f in $fala) {
  $a = [math]::Max([double]0, $f[0] - $Respiro); $b = [math]::Min($dur, $f[1] + $Respiro)
  $txt = ''
  if (-not $SemTrechos -and $fala.Count -le 60) {
    Invoke-Ffmpeg -ss (N $a) -t (N ($b - $a)) -i $wav "$t\trecho.wav"
    $txt = ((& $script:WHISPER -m $script:MODELO -l pt -f "$t\trecho.wav" -nt -np 2>$null) -join ' ').Trim()
  }
  $trechos += [pscustomobject]@{ n = $i; inicio = [math]::Round($a,2); fim = [math]::Round($b,2); texto = $txt }; $i++
}
Remove-Item "$t\trecho.wav" -ErrorAction SilentlyContinue
$trechos | ForEach-Object { "{0,2}. {1,6} a {2,6}  {3}" -f $_.n, (N $_.inicio 2), (N $_.fim 2), $_.texto } | Set-Content -Encoding UTF8 "$t\trechos.txt"

# 4. imagem: o bruto está "lavado" (perfil flat/log)?
$st = & ffmpeg -hide_banner -ss (N ($dur/2)) -i $Video -frames:v 1 -vf "scale=540:-2,signalstats,metadata=print:file=-" -f null - 2>$null | Out-String
$ylow = [double]::Parse([regex]::Match($st, 'YLOW=([\d\.]+)').Groups[1].Value, $Global:Inv)
$sat = [double]::Parse([regex]::Match($st, 'SATAVG=([\d\.]+)').Groups[1].Value, $Global:Inv)
$flat = ($ylow -gt 45 -and $sat -lt 8)

# 5. folha de quadros (1 a cada ~2 s)
$fps = N ([math]::Max(0.2, [math]::Min([double]1, 16 / $dur))) 3
Invoke-Ffmpeg -i $Video -vf "fps=$fps,scale=240:-2,drawtext=fontfile='C\:/Windows/Fonts/arial.ttf':text='%{pts\:hms}':x=4:y=4:fontsize=16:fontcolor=yellow:box=1:boxcolor=black,tile=8x2" '-q:v' 4 "$t\quadros_%02d.jpg"

$res = [pscustomobject]@{
  video = $Video; nome = $nome; duracao = [math]::Round($dur,2); largura = $w; altura = $h
  orientacao = if ($h -gt $w) { 'vertical' } else { 'horizontal' }
  bruto_lavado = $flat; ylow = $ylow; saturacao = $sat
  pausas = $pausas; trechos = $trechos; pasta = $t
}
$res | ConvertTo-Json -Depth 5 | Set-Content -Encoding UTF8 "$t\analise.json"
"== Análise de $nome =="
"Duração: $(N $dur 1) s | $w x $h ($($res.orientacao)) | bruto lavado: $flat"
"Trechos de fala (com respiro de $Respiro s):"
Get-Content "$t\trechos.txt" -Encoding UTF8
"Arquivos: $t"
