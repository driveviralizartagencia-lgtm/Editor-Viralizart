# Corta, corrige a imagem, aplica a cor da marca, ajusta o volume e confere.
# Uso: cortar.ps1 -Video <arquivo> -Segmentos "4.32-10.42@1,10.72-14.92@1.12,..." -Marca HomeFit [-Correcao auto|sim|nao] [-Formato auto|vertical|horizontal] [-SemCor]
# "@zoom" é opcional (padrão 1). Saída: <pasta-editor>\previas\<nome>-corte.mp4 (+ lista-cortes.txt em _tecnico\<nome>)
param(
  [Parameter(Mandatory)][string]$Video,
  [Parameter(Mandatory)][string]$Segmentos,
  [string]$Marca,
  [ValidateSet('auto','sim','nao')][string]$Correcao = 'auto',
  [ValidateSet('auto','vertical','horizontal')][string]$Formato = 'auto',
  [switch]$SemCor,
  [string]$Saida
)
. "$PSScriptRoot\comum.ps1"; Assert-Ferramentas
$Video = (Resolve-Path $Video).Path
$nome = [IO.Path]::GetFileNameWithoutExtension($Video)
$t = Join-Path $Global:PastaEditor "_tecnico\$nome"; New-Item -ItemType Directory -Force $t | Out-Null
if (-not $Saida) { $Saida = Join-Path $Global:PastaEditor "previas\$nome-corte.mp4" }
$m = if ($Marca) { Get-Marca $Marca } else { $null }

$segs = @(); foreach ($s in ($Segmentos -split ',')) {
  if ($s -notmatch '^\s*([\d\.]+)\s*-\s*([\d\.]+)\s*(?:@\s*([\d\.]+))?\s*$') { throw "Segmento inválido: '$s' (use inicio-fim@zoom, ex.: 4.32-10.42@1.12)" }
  $segs += ,@([double]::Parse($Matches[1],$Global:Inv), [double]::Parse($Matches[2],$Global:Inv), $(if ($Matches[3]) { [double]::Parse($Matches[3],$Global:Inv) } else { 1.0 }))
}

# orientação de saída
$an = Get-Content "$t\analise.json" -Raw -Encoding UTF8 -ErrorAction SilentlyContinue | ConvertFrom-Json
if (-not $an) { & "$PSScriptRoot\analisar.ps1" -Video $Video -SemTrechos | Out-Null; $an = Get-Content "$t\analise.json" -Raw -Encoding UTF8 | ConvertFrom-Json }
$alvo = if ($Formato -ne 'auto') { $Formato } else { $an.orientacao }
$W, $H = if ($alvo -eq 'vertical') { 1080, 1920 } else { 1920, 1080 }
$recorte = ''
if ($an.orientacao -ne $alvo) { $recorte = if ($alvo -eq 'vertical') { 'crop=ih*9/16:ih,' } else { 'crop=iw:iw*9/16,' } }

# imagem
$usarCorrecao = ($Correcao -eq 'sim') -or ($Correcao -eq 'auto' -and $an.bruto_lavado)
$fix = "curves=all='0/0 0.25/0.02 0.42/0.22 0.58/0.52 0.80/0.85 0.90/0.97 1/1',eq=saturation=2.3"
$cadeia = @(); if ($usarCorrecao) { $cadeia += $fix }; if (-not $SemCor) { $cadeia += (Get-CorVideo $m) }; $cadeia += 'format=yuv420p'

$n = $segs.Count
$f = "[0:a:0]pan=stereo|c0=c0|c1=c0,asplit=$n" + ((0..($n-1) | ForEach-Object { "[as$_]" }) -join '') + ";[0:v]split=$n" + ((0..($n-1) | ForEach-Object { "[vs$_]" }) -join '') + ";"
$c = ''
for ($i = 0; $i -lt $n; $i++) {
  $a, $b, $z = $segs[$i]; $zs = N $z 4
  $f += "[vs$i]trim=$(N $a):$(N $b),setpts=PTS-STARTPTS,${recorte}crop=iw/${zs}:ih/${zs}:(iw-iw/${zs})/2:(ih-ih/${zs})*0.35,scale=${W}:${H}:flags=lanczos,setsar=1[v$i];"
  $f += "[as$i]atrim=$(N $a):$(N $b),asetpts=PTS-STARTPTS,afade=t=in:d=0.01,afade=t=out:st=$(N ($b-$a-0.015)):d=0.015[a$i];"
  $c += "[v$i][a$i]"
}
$base = $f + "${c}concat=n=${n}:v=1:a=1[vc][ac];[vc]$($cadeia -join ',')[v];"

# volume em 2 passagens (-14 LUFS)
$o = & ffmpeg -hide_banner -i $Video -filter_complex ($base + "[ac]loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json[a]") -map "[v]" -map "[a]" -f null - 2>&1 | Out-String
$k = $o.LastIndexOf('{'); $j = $o.Substring($k, $o.LastIndexOf('}') - $k + 1) | ConvertFrom-Json
$ln = "loudnorm=I=-14:TP=-1.5:LRA=11:measured_I=$($j.input_i):measured_TP=$($j.input_tp):measured_LRA=$($j.input_lra):measured_thresh=$($j.input_thresh):offset=$($j.target_offset):linear=true"
Invoke-Ffmpeg -i $Video -filter_complex ($base + "[ac]$ln,aresample=48000[a]") -map "[v]" -map "[a]" -r 25 '-c:v' libx264 -preset slow -crf 18 '-c:a' aac '-b:a' 192k -movflags +faststart $Saida

# lista de cortes (o que saiu)
$lista = @("Lista de cortes - $nome (bruto $(N $an.duracao 1) s)"); $cur = 0.0
foreach ($s in $segs) { if ($s[0] -gt $cur + 0.02) { $lista += "  sai  $(N $cur 2) a $(N $s[0] 2)" }; $cur = $s[1] }
if ($cur -lt $an.duracao - 0.02) { $lista += "  sai  $(N $cur 2) ao fim" }
$lista += "Zoom por trecho: " + (($segs | ForEach-Object { N $_[2] 2 }) -join ' / ')
$lista | Set-Content -Encoding UTF8 "$t\lista-cortes.txt"

# conferência
$dv = Get-Duracao $Saida 'v'; $da = Get-Duracao $Saida 'a'
$sobra = @(Get-Pausas $Saida 0.25 | Where-Object { $_.inicio -gt 0.05 -and $null -ne $_.fim })
$lufs = Get-Loudness $Saida
"== Corte pronto: $Saida =="
"Imagem $(N $dv 2) s | som $(N $da 2) s | diferença $(N ([math]::Abs($dv-$da)) 2) s"
"Volume: $lufs LUFS (meta -14) | pausas >= 0,25 s que sobraram: $($sobra.Count)"
"Correção de bruto lavado: $usarCorrecao | cor: $(if ($SemCor) {'não'} else { if ($m) { $m.cor_video } else { 'cor-fitclub' } }) | formato: $alvo ${W}x${H}"
$lista
