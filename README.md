# Criativos do Trackdeck

Vídeos e imagens do Trackdeck feitos e julgados por agentes. Você pede, eles fazem, e o resultado aprovado fica em `delivered/`. Nada é publicado daqui.

## Usar

```bash
cd trackdeck-media
claude
/creative-run readme-hero en
```

Formatos: `readme-hero` (vídeo de 15 a 30 s), `feature-clip` (5 a 12 s) e `social-preview` (capa de 1280 × 640). Idiomas: `en` e `pt`.

Quando o app mudar, atualize as telas:

```bash
scripts/capture.sh /Applications/Trackdeck.app
```

## Como funciona

1. **Diretor** escreve duas histórias concorrentes. Um script confere duração, tempo de leitura, frases proibidas e se cada afirmação tem uma tela real que a prove.
2. **Dois montadores** constroem os filmes no HyperFrames, em paralelo.
3. **Portão automático** confere texto, origem de cada imagem, formato, tamanho, tela vazia, imagem parada e flashes. Só depois disso o júri vê.
4. **Três juízes independentes** olham os quadros, sem saber quem fez nem em que tentativa está:
   - verdade: tudo o que aparece existe no app;
   - acabamento: legível, consistente e sério;
   - espectador: alguém que nunca viu o app responde a um questionário. O gabarito fica fora do alcance dele.
5. **Correção** só do que foi reprovado, com no máximo três rodadas. Se nenhum filme passar, a pipeline para e não entrega o "menos pior".
6. **Desempate** às cegas, com a ordem trocada entre os votos.
7. **Calibração.** Antes de confiar no júri, a pipeline planta quatro defeitos em cópias do filme: afirmação falsa, controle inventado, texto ilegível e filme sem o gesto. Se um juiz deixar passar o seu, a entrega é bloqueada. Mudar regra, agente ou fato exige calibrar de novo.

## Gestos sem filmar a mão

O próprio app grava o painel quadro a quadro e informa onde o dedo está. O filme usa essa gravação e põe uma marca redonda no ponto exato. A tecla é desenhada. Nada de mão ou Mac gerado por IA.

## Mudar as regras

As regras ficam bloqueadas durante uma produção. Para editar, abra com `TRACKDECK_MAINTAIN=1 claude`.

- `product/facts.json`: o que pode ser dito.
- `product/checks.json`: o que os juízes conferem.
- `product/style.md`: o visual.

## Limites

Os guards evitam erros dos agentes. Eles não são uma barreira de segurança contra alguém mal-intencionado com acesso ao seu Mac. Um júri de agentes também erra: a calibração mede quatro defeitos conhecidos, não o gosto do público.

Requisitos: Claude Code, Node 22.19 ou mais novo, FFmpeg e Python 3.9 ou mais novo.
