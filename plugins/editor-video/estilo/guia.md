# Guia de estilo da agência (aprovado em 01/12/2026)

Exemplos visuais em `estilo/exemplos/`. Regras da marca (`marcas/<marca>/marca.json` e `marca.md`) vencem este guia quando conflitarem.

## 1. Corte
- Tirar toda pausa de **0,25 s ou mais**; deixar **0,08 s de respiro** em cada emenda (subir para 0,12 s se engolir sílaba). Nunca cortar no meio de palavra.
- Errou e repetiu: fica a **última tomada inteira**.
- Tirar "éééé", "hmm", estalos de boca.
- **Tirar falas de bastidor** no começo/fim ("gravando", "vai fazer de novo?", "pode falar", "corta").
- Take parado e longo: **escada de zoom** por trecho — 1,0 → 1,12 → 1,0 → 1,12 → 1,22 (punch-in seco, sem animação). Só quando o bruto tiver resolução sobrando (4K) ou o zoom for ≤ 1,12 em 1080p.
- Formato padrão: vertical 1080x1920, 25 fps. Volume **-14 LUFS**, pico -1,5 dB.

## 2. Imagem e cor
- Corrigir antes de estilizar. Bruto "lavado" (perfil flat/log: preto acinzentado, quase sem cor) → curva de contraste + saturação (o script faz sozinho quando detecta).
- Cor padrão **cor-fitclub**: comercial limpo, ambiente claro e levemente frio, preto profundo, altas luzes suaves, azul/roxo e pele em destaque.
- **Nunca** colocar sombreado, vinheta ou degradê colorido por cima da imagem. Só a cor do vídeo.
- Limites: fundo desfocado vem da lente; foco errado, partes estouradas e luz ruim no rosto não têm conserto.

## 3. Legenda = lettering (o mais importante)
Referência: `exemplos/lettering-*.jpg`.
- **Uma trilha só de texto.** Não existe legenda corrida + título. Nada no canto superior.
- O texto é uma **versão editada da fala** — palavras-chave, não transcrição palavra por palavra.
- **Bloco centralizado** na altura do peito (topo do bloco em ~58% da altura), que **cresce linha a linha** no tempo exato em que a palavra é dita. Quando a ideia termina, o bloco inteiro some.
- Estrutura: **linha pequena** (fonte "pequena" da marca, espaçada) em cima → **palavras grandes** (fonte "grande") embaixo, **entrelinha bem apertada**. Pode ter linha pequena entre ou abaixo das grandes.
- Grandes ocupam até ~88% da largura; palavras longas diminuem para caber.
- Cores: texto branco + **palavra-chave na cor de destaque** da marca (normalmente a última linha grande do bloco). No máximo 1–2 linhas destacadas por bloco.
- **Motion (padrão desde o FitClub, 12/2026)** — movimento suave, sem trancos:
  - toda linha entra **desfocada → nítida subindo um pouco**; a grande vem levemente maior e assenta no tamanho;
  - **palavra-chave** (cor de destaque) entra com "pop" maior e ganha um **sublinhado na cor de destaque que se desenha** da esquerda para a direita;
  - **selo** = caixa na cor de destaque que abre como cortina, e o texto desliza para dentro;
  - **risco vermelho** diagonal para negar uma ideia (mito → verdade);
  - quando a ideia acaba, o **bloco inteiro sai deslizando para a esquerda com desfoque** (não some seco).
  - O motion antigo (grande deslizando da esquerda, saída seca) continua disponível com `-Motion 1`.
- Fonte condensada (ex.: Anton) fica pequena no tamanho padrão: use `"tamanhos"` no `marca.json` (ex.: `{"pequena":1.1,"grande":1.3,"selo":1.45}`).
- Sombra preta suave nas letras, sem caixa atrás do texto.
- Blocos de 2 a 4 linhas, 1 bloco por ideia (~2–4 s). Não deixar o vídeo sem texto por mais de ~1 s enquanto ela fala.
- Use selo para dado concreto/local/oferta ("NO CONDOMÍNIO", "RESULTADO", "LINK DA BIO"); use risco quando a fala desmonta uma crença ("é só comprar equipamentos").

## 4. Contraste do texto com o fundo (obrigatório)
Aprendido no BrasTur R01: texto branco sumia no céu claro.
- **Antes de renderizar, confira o fundo atrás de cada bloco de texto, cena por cena.** Céu claro, parede branca, areia, neblina e luz estourada são os casos de risco.
- **Texto claro sobre fundo claro nunca vai só com sombra suave.** Correção padrão, nesta ordem:
  1. **Contorno fino (2–4 px) na cor escura da marca** (`"contorno"` no `marca.json`) + **sombra preta forte**.
  2. Se ainda não ler: sombra maior ou escurecer levemente o fundo **só atrás do texto** (nunca sombreado colorido na tela inteira).
- **Caixa de destaque com cor parecida com o fundo** (ex.: azul-clara sobre céu azul): troque **só naquela cena** pela cor escura da marca (`"cor": "marca"` na linha do selo, ou ajuste no ASS).
- **Logo** sobre fundo claro: versão que contrasta ou sombra suave por baixo.
- **Não inverter a paleta como primeira solução** (texto escuro em caixa branca foi testado e rejeitado): mantenha as cores da marca e resolva com contorno e sombra.
- Na entrega, diga que conferiu o contraste em todas as cenas e quais precisaram de ajuste.

## 5. Encerramento
- Vinheta da marca colada no fim (`marcas/<marca>/<vinheta>`), corte seco.

## 6. Aprovações (sempre)
1. Lista de cortes → espera ok antes de cortar (a não ser que o editor peça teste direto).
2. Tabela de blocos de lettering (tempo | fala | lettering) → espera ok antes de renderizar.
3. Entrega em `previas/` com a conferência (duração imagem = som, volume, folha de quadros).
