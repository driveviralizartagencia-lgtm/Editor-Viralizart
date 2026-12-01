---
name: configurar
description: Prepara o computador do editor para o editor de vídeo — confere e instala FFmpeg, whisper.cpp e o modelo de transcrição, e cria a pasta de trabalho meu-editor. Use na primeira vez ou quando um script disser que faltam ferramentas.
---

# Configurar o editor de vídeo (Windows)

1. Verifique o estado:
   `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/configurar.ps1"`
2. Se faltar algo, explique ao editor em linguagem simples o que será instalado e de onde, e **espere o ok**:
   - FFmpeg — pelo winget (pacote `Gyan.FFmpeg`).
   - whisper.cpp — release oficial `whisper-bin-x64.zip` do GitHub `ggml-org/whisper.cpp`, em `%LOCALAPPDATA%\Programs\whisper.cpp`.
   - Modelo `ggml-small.bin` (~466 MB) do Hugging Face `ggerganov/whisper.cpp`.
   - Pasta de trabalho `%USERPROFILE%\meu-editor`.
   Nada disso pede senha de administrador.
3. Depois do ok: rode o mesmo comando com `-Instalar` (demora alguns minutos por causa do modelo; rode em segundo plano se a ferramenta permitir).
4. Rode a verificação de novo e mostre o resultado. Se o FFmpeg acabou de ser instalado e ainda não aparece, peça para o editor fechar e abrir o Claude (o PATH só atualiza em sessão nova).
5. Termine explicando o uso: colocar o vídeo em `meu-editor\originais\` e chamar `/editor-video:editar <marca> <arquivo>`.
