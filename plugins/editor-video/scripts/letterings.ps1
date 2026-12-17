# Gera o arquivo de letterings (.ass) no padrão da agência: bloco central que cresce linha a linha.
# Uso: letterings.ps1 -Blocos <blocos.json> -Marca HomeFit [-Saida arquivo.ass] [-Topo 0.58] [-Largura 1080] [-Altura 1920]
#
# blocos.json = lista de blocos (uma ideia da fala cada):
# [
#   { "fim": 2.87, "linhas": [ {"t":0.07,"tipo":"p","texto":"MUITA GENTE ACHA QUE"},
#                              {"t":1.25,"tipo":"g","texto":"MONTAR UM"},
#                              {"t":1.76,"tipo":"g","texto":"ESPAÇO","cor":"destaque"} ] },
#   { "fim": 6.25, "linhas": [ ... ], "risco": {"t":5.70,"de":1,"ate":2} }
# ]
# tipo: p = linha pequena | g = palavra grande (entra deslizando) | s = selo (caixa que abre como cortina)
# cor: texto (padrão) | destaque | marca | #RRGGBB      risco: corta da grande nº "de" até a nº "ate" (contando só as grandes do bloco)
# -Motion 2 (padrão, aprovado no FitClub): entrada com desfoque + subida, destaque com "pop" e sublinhado que se desenha, saída do bloco deslizando p/ esquerda com desfoque
param([Parameter(Mandatory)][string]$Blocos, [Parameter(Mandatory)][string]$Marca, [string]$Saida, [double]$Topo = 0.583, [int]$Largura = 1080, [int]$Altura = 1920, [ValidateSet(1,2)][int]$Motion = 2)
. "$PSScriptRoot\comum.ps1"; $null = Find-Ffmpeg
$m = Get-Marca $Marca
$bl = Get-Content $Blocos -Raw -Encoding UTF8 | ConvertFrom-Json
if (-not $Saida) { $Saida = [IO.Path]::ChangeExtension((Resolve-Path $Blocos).Path, '.ass') }

$fp = $m.fontes.pequena; $fg = $m.fontes.grande; $fs = $m.fontes.selo
$fontesDir = Join-Path $m.pasta 'fontes'

# --- calibração: mede como o libass desenha cada fonte (largura de "EQUIPAMENTOS", altura da caixa alta, folga do topo) ---
$calDir = Join-Path $Global:PastaEditor '_tecnico\_calibracao'; New-Item -ItemType Directory -Force $calDir | Out-Null
$calArq = Join-Path $calDir "$($m.nome).json"
$assinatura = "$($fp.arquivo)|$($fg.arquivo)|$($fs.arquivo)"
$cal = if (Test-Path $calArq) { Get-Content $calArq -Raw | ConvertFrom-Json } else { $null }
if (-not $cal -or $cal.assinatura -ne $assinatura) {
  $estilos = ''; $ev = ''; $y = 100
  foreach ($k in 'pequena','grande','selo') { $f = $m.fontes.$k; $b = if ($f.negrito) { 1 } else { 0 }
    $estilos += "Style: $k,$($f.familia),100,&H00FFFFFF,&H00FFFFFF,&H00000000,&H00000000,$b,0,0,0,100,100,0,0,1,0,0,7,0,0,0,1`r`n"
    $ev += "Dialogue: 0,0:00:00.00,0:00:01.00,$k,,0,0,0,,{\pos(20,$y)}EQUIPAMENTOS`r`n"; $y += 400 }
  $probe = "[Script Info]`r`nScriptType: v4.00+`r`nPlayResX: 3000`r`nPlayResY: 1300`r`n`r`n[V4+ Styles]`r`nFormat: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding`r`n$estilos`r`n[Events]`r`nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text`r`n$ev"
  Set-Content -Encoding UTF8 "$calDir\probe.ass" $probe
  Invoke-Ffmpeg -f lavfi -i "color=c=black:s=3000x1300" -vf "subtitles='$(ConvertTo-FiltroCaminho "$calDir\probe.ass")':fontsdir='$(ConvertTo-FiltroCaminho $fontesDir)'" '-frames:v' 1 -update 1 "$calDir\probe.png"
  Add-Type -AssemblyName System.Drawing
  $bm = [System.Drawing.Bitmap]::FromFile("$calDir\probe.png"); $res = @{}; $y0 = 100
  foreach ($k in 'pequena','grande','selo') { $minx=9999;$maxx=0;$miny=9999;$maxy=0
    for ($x=0; $x -lt 3000; $x+=2) { for ($yy=$y0; $yy -lt $y0+300; $yy+=2) { if ($bm.GetPixel($x,$yy).R -gt 128) { if($x -lt $minx){$minx=$x}; if($x -gt $maxx){$maxx=$x}; if($yy -lt $miny){$miny=$yy}; if($yy -gt $maxy){$maxy=$yy} } } }
    if ($maxx -eq 0) { $bm.Dispose(); throw "A fonte '$($m.fontes.$k.familia)' ($k) não carregou. Confira o nome da família no marca.json." }
    $res[$k] = @{ largura = ($maxx-$minx)/100.0; caixa = ($maxy-$miny)/100.0; topo = ($miny-$y0)/100.0 }; $y0 += 400 }
  $bm.Dispose()
  $cal = [pscustomobject]@{ assinatura = $assinatura; pequena = $res.pequena; grande = $res.grande; selo = $res.selo }
  $cal | ConvertTo-Json -Depth 4 | Set-Content $calArq
  $cal = Get-Content $calArq -Raw | ConvertFrom-Json
}

# largura de um texto qualquer: proporção medida pelo GDI, escalada pela calibração do libass
Add-Type -AssemblyName System.Drawing
$bmpMedida = New-Object System.Drawing.Bitmap 10,10
$g = [System.Drawing.Graphics]::FromImage($bmpMedida); $sfmt = [System.Drawing.StringFormat]::GenericTypographic
# as coleções de fonte precisam continuar vivas enquanto as fontes forem usadas (senão o GDI+ lê memória liberada)
$colecoes = @{}; $fam = @{}; foreach ($k in 'grande','selo') { $colecoes[$k] = New-Object System.Drawing.Text.PrivateFontCollection; $colecoes[$k].AddFontFile((Join-Path $m.pasta $m.fontes.$k.arquivo)); $ff = $colecoes[$k].Families[0]
  $sty = if ($ff.IsStyleAvailable([System.Drawing.FontStyle]::Bold)) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
  $fam[$k] = New-Object System.Drawing.Font($ff, [single]100, $sty, [System.Drawing.GraphicsUnit]::Pixel) }
$ref = @{}; foreach ($k in 'grande','selo') { $ref[$k] = $g.MeasureString('EQUIPAMENTOS', $fam[$k], 9000, $sfmt).Width }
function Get-Largura($k, $txt, $tam) { $g.MeasureString($txt, $fam[$k], 9000, $sfmt).Width / $ref[$k] * $cal.$k.largura * $tam }

function Get-Cor($nomeCor) { if (-not $nomeCor) { $nomeCor = 'texto' }; if ($nomeCor -like '#*') { return ConvertTo-CorAss $nomeCor }; ConvertTo-CorAss $m.cores.$nomeCor }

# --- medidas do padrão (pensadas em 1080 de largura; escalam com a resolução) ---
$esc = $Largura / 1080.0
# caixa alta: ~29 px na pequena, ~88 px na grande, ~31 px no selo (aprovado no teste C5141)
$SM = [math]::Round(29 * $esc / $cal.pequena.caixa)
$BG = [math]::Round(88 * $esc / $cal.grande.caixa)
$SE = [math]::Round(31 * $esc / $cal.selo.caixa)
# fontes condensadas pedem tamanho maior: "tamanhos" opcional no marca.json multiplica cada tipo (ex.: {"grande":1.25,"selo":1.4})
if ($m.tamanhos) { if ($m.tamanhos.pequena) { $SM = [math]::Round($SM*$m.tamanhos.pequena) }; if ($m.tamanhos.grande) { $BG = [math]::Round($BG*$m.tamanhos.grande) }; if ($m.tamanhos.selo) { $SE = [math]::Round($SE*$m.tamanhos.selo) } }
$CX = [math]::Round($Largura / 2); $MAXW = 0.88 * $Largura; $TOPCAP = [math]::Round($Topo * $Altura)
$cT = Get-Cor 'texto'; $corFundoSelo = Get-Cor $m.selo.fundo; $corTextoSelo = Get-Cor $m.selo.texto; $corRisco = Get-Cor 'risco'
# contraste: se a marca define "contorno", o texto ganha contorno fino nessa cor (guia, seção 4)
$temContorno = [bool]$m.cores.contorno
$corContorno = if ($temContorno) { (ConvertTo-CorAss $m.cores.contorno).TrimEnd('&') } else { '&H00000000' }
$espContorno = if ($temContorno) { [math]::Round(3 * $esc, 1) } else { 0 }
$mov = [math]::Round(70 * $esc)

$ev = @()
# ---------- Motion 2 ----------
if ($Motion -eq 2) {
  $SAI = 0.24; $dx = [math]::Round(90 * $esc); $sobe = [math]::Round(26 * $esc); $corDest = Get-Cor 'destaque'
  $sombra = "\1c&H000000&\1a&H50&\3c&H000000&\3a&H50&\bord$([math]::Round(4*$esc))\blur9"
  # um elemento = entrada/permanência até (fim-SAI) + saída deslizando; $ent recebe as tags de entrada, $x,$y a posição final
  function Add-El($lay, $st, $fim, $sty, $x, $y, $ent, $extra, $txt, [switch]$Desenho) {
    $e = [math]::Max($st + 0.05, $fim - $SAI)
    $script:ev += "Dialogue: $lay,$(Format-TempoAss $st),$(Format-TempoAss $e),$sty,,0,0,0,,{\an$(if($Desenho){7}else{8})$ent$extra}$txt"
    $mv = "\move($x,$y,$($x-$dx),$y,0,$([int]($SAI*1000)))"
    $script:ev += "Dialogue: $lay,$(Format-TempoAss $e),$(Format-TempoAss $fim),$sty,,0,0,0,,{\an$(if($Desenho){7}else{8})$mv$extra\t(0,$([int]($SAI*1000)),\blur10)\fad(0,$([int]($SAI*1000)))}$txt"
  }
  foreach ($b in $bl) {
    $cur = $null; $prev = ''; $geo = @(); $fim = [double]$b.fim
    foreach ($l in $b.linhas) {
      $st = [double]$l.t; $k = $l.tipo; $tx = $l.texto.ToUpper(); $c = Get-Cor $l.cor; $ehDest = ($l.cor -eq 'destaque')
      $gap = if ($null -eq $cur) { 0 } elseif ($prev -eq 'p') { 16*$esc } elseif ($k -eq 'g' -and $prev -eq 'g') { 14*$esc } else { 20*$esc }
      $top = if ($null -eq $cur) { $TOPCAP } else { $cur + $gap }
      if ($k -eq 'p') {
        $y = [math]::Round($top - $cal.pequena.topo*$SM)
        $in = { param($xx,$yy) "\move($xx,$($yy+$sobe),$xx,$yy,0,260)\blur6\t(0,260,0.5,\blur0)\fad(160,0)" }
        Add-El 3 $st $fim 'Peq' ($CX+4) ($y+6) (& $in ($CX+4) ($y+6)) $sombra $tx
        Add-El 4 $st $fim 'Peq' $CX $y (& $in $CX $y) "\1c$c" $tx
        $cur = $top + $cal.pequena.caixa*$SM
      } elseif ($k -eq 'g') {
        $sz = $BG; $w = Get-Largura 'grande' $tx $sz
        if ($w -gt $MAXW) { $sz = [math]::Floor($sz*$MAXW/$w); $w = Get-Largura 'grande' $tx $sz }
        $y = [math]::Round($top - $cal.grande.topo*$sz); $esc0 = if ($ehDest) { 118 } else { 106 }
        $in = { param($xx,$yy) "\move($xx,$($yy+[math]::Round($sobe*1.4)),$xx,$yy,0,300)\fscx$esc0\fscy$esc0\blur12\t(0,300,0.45,\fscx100\fscy100\blur0)\fad(140,0)" }
        Add-El 3 $st $fim 'Grande' ($CX+4) ($y+8) (& $in ($CX+4) ($y+8)) "\fs$sz$sombra" $tx
        Add-El 4 $st $fim 'Grande' $CX $y (& $in $CX $y) "\fs$sz\1c$c" $tx
        $capH = $cal.grande.caixa*$sz
        if ($ehDest) {  # sublinhado que se desenha da esquerda p/ direita
          $ux1 = [math]::Round($CX - $w/2); $ux2 = [math]::Round($CX + $w/2); $uy1 = [math]::Round($top + $capH + 12*$esc); $uy2 = $uy1 + [math]::Round(8*$esc)
          $us = $st + 0.22
          Add-El 3 $us $fim 'Peq' 4 7 "\pos(4,7)\clip($ux1,0,$ux1,$Altura)\t(0,280,0.5,\clip($ux1,0,$($ux2+4),$Altura))" "\bord0\1c&H000000&\1a&H60&\blur6" "{\p1}m $ux1 $uy1 l $ux2 $uy1 l $ux2 $uy2 l $ux1 $uy2{\p0}" -Desenho
          Add-El 4 $us $fim 'Peq' 0 0 "\pos(0,0)\clip($ux1,0,$ux1,$Altura)\t(0,280,0.5,\clip($ux1,0,$ux2,$Altura))" "\bord$([math]::Round(2*$esc))\shad0\1c$corDest" "{\p1}m $ux1 $uy1 l $ux2 $uy1 l $ux2 $uy2 l $ux1 $uy2{\p0}" -Desenho
          $capH += 22*$esc
        }
        $geo += ,@($top, ($cal.grande.caixa*$sz), $w)
        $cur = $top + $capH
      } elseif ($k -eq 's') {
        $w = Get-Largura 'selo' $tx $SE; $padx = 22*$esc; $pady = 14*$esc; $cap = $cal.selo.caixa*$SE
        $x1 = [math]::Round($CX - $w/2 - $padx); $x2 = [math]::Round($CX + $w/2 + $padx); $y1 = [math]::Round($top); $y2 = [math]::Round($top + $cap + 2*$pady)
        $box = "{\p1}m $x1 $y1 l $x2 $y1 l $x2 $y2 l $x1 $y2{\p0}"
        Add-El 3 $st $fim 'Peq' 5 8 "\pos(5,8)\clip($x1,0,$x1,$Altura)\t(0,220,0.5,\clip($x1,0,$($x2+5),$Altura))" "\bord0\1c&H000000&\1a&H60&\blur8" $box -Desenho
        Add-El 4 $st $fim 'Peq' 0 0 "\pos(0,0)\clip($x1,0,$x1,$Altura)\t(0,220,0.5,\clip($x1,0,$x2,$Altura))" "\bord0\shad0\1c$corFundoSelo" $box -Desenho
        $ys = [math]::Round($y1 + $pady - $cal.selo.topo*$SE)
        Add-El 5 ($st+0.14) $fim 'Selo' $CX $ys "\move($($CX-[math]::Round(30*$esc)),$ys,$CX,$ys,0,220)\blur6\t(0,220,0.5,\blur0)\fad(120,0)" "\1c$(if ($l.cor) { $c } else { $corTextoSelo })" $tx
        $cur = $y2
      } else { throw "Tipo de linha desconhecido: '$k' (use p, g ou s)" }
      $prev = $k
    }
    if ($b.risco) {
      $r = $b.risco; $a = $geo[[int]$r.de-1]; $z = $geo[[int]$r.ate-1]; $wmax = [math]::Max($a[2],$z[2]) + 70*$esc
      $xa = [math]::Round($CX - $wmax/2); $xb = [math]::Round($CX + $wmax/2); $ya = [math]::Round($z[0] + $z[1]*0.7); $yb = [math]::Round($a[0] + $a[1]*0.3); $esp = [math]::Round(14*$esc)
      Add-El 6 ([double]$r.t) $fim 'Peq' 0 0 "\pos(0,0)\clip($xa,0,$xa,$Altura)\t(0,200,0.5,\clip($xa,0,$xb,$Altura))" "\1c$corRisco\bord0\shad0" "{\p1}m $xa $ya l $xb $yb l $xb $($yb+$esp) l $xa $($ya+$esp){\p0}" -Desenho
    }
  }
}
# ---------- Motion 1 (antigo, aprovado no C5141): -Motion 1 ----------
foreach ($b in $(if ($Motion -eq 1) { $bl } else { @() })) {
  $cur = $null; $prev = ''; $geo = @(); $en = Format-TempoAss $b.fim
  foreach ($l in $b.linhas) {
    $st = [double]$l.t; $k = $l.tipo; $tx = $l.texto.ToUpper(); $c = Get-Cor $l.cor; $s0 = Format-TempoAss $st
    $gap = if ($null -eq $cur) { 0 } elseif ($prev -eq 'p') { 16*$esc } elseif ($k -eq 'g' -and $prev -eq 'g') { 14*$esc } else { 20*$esc }
    $top = if ($null -eq $cur) { $TOPCAP } else { $cur + $gap }
    if ($k -eq 'p') {
      $y = [math]::Round($top - $cal.pequena.topo*$SM)
      $ev += "Dialogue: 3,$s0,$en,Peq,,0,0,0,,{\an8\pos($($CX+2),$($y+3))\1c&H000000&\1a&H80&\3c&H000000&\3a&H80&\blur5\fad(110,130)}$tx"
      $ev += "Dialogue: 4,$s0,$en,Peq,,0,0,0,,{\an8\pos($CX,$y)\1c$c\fad(110,130)}$tx"
      $cur = $top + $cal.pequena.caixa*$SM
    } elseif ($k -eq 'g') {
      $sz = $BG; $w = Get-Largura 'grande' $tx $sz
      if ($w -gt $MAXW) { $sz = [math]::Floor($sz*$MAXW/$w); $w = Get-Largura 'grande' $tx $sz }
      $y = [math]::Round($top - $cal.grande.topo*$sz)
      $ev += "Dialogue: 3,$s0,$en,Grande,,0,0,0,,{\an8\move($($CX-$mov+2),$($y+6),$($CX+2),$($y+6),0,130)\fs$sz\1c&H000000&\1a&H88&\3c&H000000&\3a&H88&\blur10\fad(90,130)}$tx"
      $ev += "Dialogue: 4,$s0,$en,Grande,,0,0,0,,{\an8\move($($CX-$mov),$y,$CX,$y,0,130)\fs$sz\1c$c\fad(90,130)\blur12\t(0,130,\blur0)}$tx"
      $geo += ,@($top, ($cal.grande.caixa*$sz), $w)
      $cur = $top + $cal.grande.caixa*$sz
    } elseif ($k -eq 's') {
      $w = Get-Largura 'selo' $tx $SE; $padx = 22*$esc; $pady = 14*$esc; $cap = $cal.selo.caixa*$SE
      $x1 = [math]::Round($CX - $w/2 - $padx); $x2 = [math]::Round($CX + $w/2 + $padx); $y1 = [math]::Round($top); $y2 = [math]::Round($top + $cap + 2*$pady)
      $ev += "Dialogue: 4,$s0,$en,Peq,,0,0,0,,{\an7\pos(0,0)\1c$corFundoSelo\bord0\shad0\fad(0,130)\clip($x1,$y1,$x1,$y2)\t(0,130,\clip($x1,$y1,$x2,$y2))\p1}m $x1 $y1 l $x2 $y1 l $x2 $y2 l $x1 $y2{\p0}"
      $ev += "Dialogue: 5,$(Format-TempoAss ($st+0.12)),$en,Selo,,0,0,0,,{\an8\pos($CX,$([math]::Round($y1 + $pady - $cal.selo.topo*$SE)))\1c$(if ($l.cor) { $c } else { $corTextoSelo })\fad(80,130)}$tx"
      $cur = $y2
    } else { throw "Tipo de linha desconhecido: '$k' (use p, g ou s)" }
    $prev = $k
  }
  if ($b.risco) {
    $r = $b.risco; $a = $geo[[int]$r.de-1]; $z = $geo[[int]$r.ate-1]; $wmax = [math]::Max($a[2],$z[2]) + 70*$esc
    $xa = [math]::Round($CX - $wmax/2); $xb = [math]::Round($CX + $wmax/2); $ya = [math]::Round($z[0] + $z[1]*0.7); $yb = [math]::Round($a[0] + $a[1]*0.3); $esp = [math]::Round(14*$esc)
    $ev += "Dialogue: 6,$(Format-TempoAss $r.t),$en,Peq,,0,0,0,,{\an7\pos(0,0)\1c$corRisco\bord0\shad0\fad(0,130)\clip($xa,0,$xa,$Altura)\t(0,170,\clip($xa,0,$xb,$Altura))\p1}m $xa $ya l $xb $yb l $xb $($yb+$esp) l $xa $($ya+$esp){\p0}"
  }
}
$nb = { param($f) if ($f.negrito) { 1 } else { 0 } }
$head = @"
[Script Info]
ScriptType: v4.00+
PlayResX: $Largura
PlayResY: $Altura
WrapStyle: 2
ScaledBorderAndShadow: yes

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Peq,$($fp.familia),$SM,$cT,$cT,$corContorno,&H00000000,$(& $nb $fp),0,0,0,100,100,2,0,1,$espContorno,0,8,20,20,20,1
Style: Grande,$($fg.familia),$BG,$cT,$cT,$corContorno,&H00000000,$(& $nb $fg),0,0,0,100,100,0,0,1,$espContorno,0,8,20,20,20,1
Style: Selo,$($fs.familia),$SE,$corTextoSelo,$corTextoSelo,&H00000000,&H00000000,$(& $nb $fs),0,0,0,100,100,1,0,1,0,0,8,20,20,20,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"@
Set-Content -Encoding UTF8 $Saida ($head + "`r`n" + ($ev -join "`r`n"))
"Letterings: $($ev.Count) eventos em $($bl.Count) blocos -> $Saida"
