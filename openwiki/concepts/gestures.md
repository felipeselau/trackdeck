---
type: concept
title: Zonas, gestos e desenhos
description: Geometria do painel, regras de cada gesto e reconhecimento de desenhos.
tags: [gestures, zones, shapes]
verified:
  - by: openwiki/0.11.0
    at: 2026-12-24T16:09:17.457Z
sources:
  - id: openwiki-source-462b419832d70d7ba9bca90b
    resource: repo://Sources/TrackdeckCore/GestureEngine.swift
  - id: openwiki-source-b0529ca5d0386f36443fabe1
    resource: repo://Sources/TrackdeckCore/Layout.swift
  - id: openwiki-source-f54500c1bdf1c55cd29acf78
    resource: repo://Sources/TrackdeckCore/StrokeRecognizer.swift
  - id: openwiki-source-0134f88b2c54717eb210b808
    resource: repo://Sources/TrackdeckCore/ZoneMap.swift
generated: { by: "claude-code", at: "2026-12-24T16:09:17.457Z" }
---

# Zonas, gestos e desenhos

As posições vão de 0 a 1, com origem no canto **inferior esquerdo**. Distâncias e formas usam o tamanho físico em milímetros.

## Zonas

`ZoneMap` é a única fonte da geometria, inclusive para a interface.

| Zona | Tamanho |
| --- | --- |
| Controles laterais | 12% da largura cada, na altura toda |
| Controle de baixo | 16% da altura, entre os laterais |
| Botões | 24% da altura, no alto, entre os laterais |
| Área de desenho | o que sobra no meio |

São no máximo 8 botões. Pesos de largura só valem com até 3; com mais, todos ficam iguais. Uma zona desligada não captura o toque.

## Regras do gesto

- A zona onde o dedo pousa é dona do toque até ele sair.
- Dois ou mais dedos cancelam tudo até que todos saiam.
- Um dedo que já estava no trackpad quando o painel abriu é ignorado até sair.
- Botões disparam ao levantar o dedo. É possível deslizar para outro botão; sair da fileira cancela.
- Na área de desenho, um traço começa após 3 mm. Antes disso, é um clique comum e não é retido.
- Um clique que chega até 0,4 segundo depois do fim do toque ainda é retido, por causa do toque para clicar.

## Controles deslizantes

A distância por passo é 80 mm divididos pelo número de passos da função e pela sensibilidade, com mínimo de 1 mm. Voltar na direção oposta exige só 60% de um passo.

## Desenhos

O reconhecedor compara o traço com as amostras ensinadas. Corrige rotação de até 15 graus e exige ao menos 8 mm no lado maior. O resultado é ambíguo quando a diferença entre os dois melhores candidatos é menor que 0,15.

## Testes

`ZoneMapTests.swift`, `GestureEngineTests.swift` e `StrokeRecognizerTests.swift`, em `Tests/TrackdeckCoreTests`.
