# Instalar o editor de vídeo Viralizart

Abra o app do Claude → aba **Code** → cole o texto abaixo numa conversa e vá aprovando o que ele pedir. Requisitos: Windows 10/11 e plano Claude Pro ou superior.

```
Oi! Quero instalar o editor de vídeo da Viralizart neste computador (Windows). Fale comigo em português simples. Antes de instalar qualquer coisa, me mostre o que vai instalar e espere meu ok.

1. Confira se o Git está instalado (git --version). Se não estiver, instale com: winget install --id Git.Git -e

2. No meu arquivo de configurações do Claude (%USERPROFILE%\.claude\settings.json), sem apagar nada que já exista, adicione:
"extraKnownMarketplaces": { "viralizart": { "source": { "source": "github", "repo": "driveviralizartagencia-lgtm/Editor-Viralizart" } } }
"enabledPlugins": { "editor-video@viralizart": true }
Me mostre como o arquivo ficou.

3. Baixe https://github.com/driveviralizartagencia-lgtm/Editor-Viralizart/archive/refs/heads/main.zip para uma pasta temporária, extraia e rode:
powershell -NoProfile -ExecutionPolicy Bypass -File "<pasta extraída>\plugins\editor-video\scripts\configurar.ps1"
Me diga o que falta. Depois do meu ok, rode o mesmo comando com -Instalar no final (instala FFmpeg, whisper.cpp e baixa um modelo de transcrição de uns 466 MB, então demora). No fim, apague a pasta temporária.

4. Mostre a verificação final e me diga para fechar e abrir o Claude. Explique que, depois de reabrir, eu coloco o vídeo em meu-editor\originais, abro uma conversa na pasta meu-editor e digito: /editor-video:editar HomeFit originais\NOME-DO-VIDEO.mp4
Se esse comando não aparecer depois de reabrir, me peça para digitar, uma linha de cada vez:
/plugin marketplace add driveviralizartagencia-lgtm/Editor-Viralizart
/plugin install editor-video@viralizart
```

## Depois de instalado

- Editar: `/editor-video:editar <marca> originais\<vídeo>` numa conversa aberta na pasta `meu-editor`
- Cliente novo: `/editor-video:nova-marca <nome>`
- Atualizar o editor: `/plugin marketplace update viralizart`
