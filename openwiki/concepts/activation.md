---
type: concept
title: Ativação do painel
description: Quando segurar uma tecla abre o painel, o que o fecha e quais estados o app mostra.
tags: [activation, keyboard, permissions]
verified:
  - by: openwiki/0.11.0
    at: 2026-12-24T16:20:24.141Z
sources:
  - id: openwiki-source-fdaabbfbf79f0e0fec03111e
    resource: repo://Sources/Trackdeck/Session/PadSession.swift
  - id: openwiki-source-6cf7ebd1a0eb1e987922e16e
    resource: repo://Sources/Trackdeck/Session/PadSession%2BInput.swift
  - id: openwiki-source-61f865771912e7b63c194abf
    resource: repo://Sources/Trackdeck/Session/PadSession%2BMouse.swift
  - id: openwiki-source-12fc216a54aaf24b91860af4
    resource: repo://Sources/TrackdeckCore/ActivationTracker.swift
  - id: openwiki-source-2107b547785fe84ce01e570c
    resource: repo://Sources/TrackdeckCore/Configuration.swift
  - id: openwiki-source-3837d691e316871362e28b89
    resource: repo://Sources/TrackdeckSystem/Input/InputMonitor.swift
generated: { by: "claude-code", at: "2026-12-24T16:20:24.141Z" }
---

# Ativação do painel

O painel abre quando **todas** as teclas de ativação estão pressionadas e fecha quando uma delas é solta. A tecla padrão é ⌘ direita.

## Regras

- Uma opção como "qualquer ⌘" aceita o lado esquerdo ou o direito.
- Apertar uma tecla comum fecha o painel. Ele só volta depois que todas as teclas de ativação forem soltas. Assim, atalhos como ⌘C continuam funcionando.
- As teclas F13 a F20 são retidas pelo app somente enquanto estão escolhidas como ativação.
- Durante a gravação de uma nova tecla, a sessão ignora a ativação.

## De onde vêm as teclas

`InputMonitor` usa event taps do macOS e exige a permissão Acessibilidade. Sem ela, ou com o app desligado, `LocalKeys` escuta só as teclas que chegam às janelas do próprio Trackdeck. Nesse caso, a sessão usa o executor de treino.

A permissão é conferida a cada 1,5 segundo, então o app percebe sozinho quando ela é dada ou retirada.

## Estados

`PadStatus` escolhe o primeiro que se aplica: falta permissão, desligado, macOS não entrega as teclas, nenhum trackpad, pronto. A falta de trackpad não conta como problema quando a tecla também aceita o [mouse](mouse-gestures.md).

## Testes

`Tests/TrackdeckCoreTests/ActivationTrackerTests.swift` cobre as regras e `Tests/TrackdeckTests/PadSessionTests.swift`, a sessão.
