---
name: nova-marca
description: Cadastra uma nova marca/cliente no editor de vídeo — fontes, cores, logos e vinheta — e testa se as fontes carregam. Use quando o editor quiser editar para um cliente que ainda não está cadastrado.
argument-hint: <nome da marca>
---

# Cadastrar marca

Marcas oficiais ficam no plugin (`${CLAUDE_PLUGIN_ROOT}/marcas/`), compartilhadas com a equipe. Uma marca nova começa **local**, em `%USERPROFILE%\meu-editor\marcas\<Marca>\` (os scripts procuram lá primeiro), e depois quem cuida do repositório do plugin a publica para todos.

1. Copie `${CLAUDE_PLUGIN_ROOT}/marcas/_modelo` para `%USERPROFILE%\meu-editor\marcas\<Marca>` (nome sem espaço/acento).
2. Peça ao editor para colocar lá: fontes `.ttf`/`.otf` em `fontes\`, logos PNG transparentes em `logo\` (uma para fundo claro e outra para escuro, se houver) e a vinheta de encerramento em `vinheta\` (opcional).
3. Descubra os nomes de família das fontes (o libass usa o nome Win32):
   ```
   powershell -NoProfile -Command "Add-Type -AssemblyName PresentationCore; Get-ChildItem '<pasta>\fontes' -Include *.ttf,*.otf -Recurse | % { $g = New-Object System.Windows.Media.GlyphTypeface ([uri]$_.FullName); '{0} | familia={1} | peso={2}' -f $_.Name, ($g.Win32FamilyNames.Values -join ','), $g.Weight }"
   ```
4. Tire as cores do logo (cor dominante e de destaque) e confirme com o editor qual é texto, destaque e marca.
5. Preencha `marca.json` (fontes pequena/grande/selo com `arquivo`, `familia`, `negrito`; cores; `vinheta`; `logos`) e `marca.md` (observações: o que evitar, CTA, @).
6. Teste: crie um `blocos.json` de 1 bloco (pequena + grande + selo) e rode `letterings.ps1` e `finalizar.ps1 -SemVinheta` sobre qualquer vídeo de `previas\`. Olhe a folha de quadros. Se aparecer "A fonte ... não carregou", corrija o nome da família. Repare em símbolos que a fonte desenha mal (%, R$, @) e anote no `marca.md`.
7. Para publicar para a equipe: copiar a pasta para `plugins/editor-video/marcas/` no repositório do plugin, subir a versão em `plugin.json` e publicar (ver README do repositório).
