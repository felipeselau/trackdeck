---
type: concept
title: Leitura do trackpad
description: Como os toques chegam ao app e como o ponteiro e os cliques ficam parados.
tags: [touch, trackpad, pointer]
verified:
  - by: openwiki/0.11.0
    at: 2026-12-24T16:20:24.141Z
sources:
  - id: openwiki-source-61f865771912e7b63c194abf
    resource: repo://Sources/Trackdeck/Session/PadSession%2BMouse.swift
  - id: openwiki-source-72cd2c6f2e71b4d19c0e5fe1
    resource: repo://Sources/TrackdeckSystem/Input/ClickPairing.swift
  - id: openwiki-source-ad05ccfe8c5fa9c362ddf52c
    resource: repo://Sources/TrackdeckSystem/Input/EventTap.swift
  - id: openwiki-source-3837d691e316871362e28b89
    resource: repo://Sources/TrackdeckSystem/Input/InputMonitor.swift
  - id: openwiki-source-bee63b5b8501035e137f176e
    resource: repo://Sources/TrackdeckSystem/Input/PointerHold.swift
  - id: openwiki-source-4c23f7f4ef743e270773000d
    resource: repo://Sources/TrackdeckSystem/Touch/DeviceArbiter.swift
  - id: openwiki-source-98610cd6f4e35694bd1d7ba6
    resource: repo://Sources/TrackdeckSystem/Touch/FrameMailbox.swift
  - id: openwiki-source-d7ff69abd58946432eb21d6d
    resource: repo://Sources/TrackdeckSystem/Touch/MultitouchLibrary.swift
  - id: openwiki-source-15e971c573479d4dc1b65880
    resource: repo://Sources/TrackdeckSystem/Touch/MultitouchTouchSource.swift
generated: { by: "claude-code", at: "2026-12-24T16:20:24.141Z" }
---

# Leitura do trackpad

O app lê os dedos pela biblioteca privada `MultitouchSupport`, carregada em tempo de execução. Se uma função obrigatória faltar, a leitura falha com um erro em vez de derrubar o app. Uma mudança da Apple nessa biblioteca é um risco a verificar em cada versão nova do macOS.

## Dos dispositivos aos quadros

- **Filtro:** famílias de Magic Mouse e superfícies fora do tamanho esperado são descartadas.
- **Fila:** `FrameMailbox` leva os quadros para a thread principal. Com 8 pendentes, junta quadros seguidos do mesmo dispositivo e dos mesmos dedos.
- **Um dono por vez:** com vários trackpads, `DeviceArbiter` entrega só os toques do primeiro que foi tocado, até o dedo sair.
- **Mudanças:** conectar um trackpad ou acordar o Mac provoca nova busca. Um toque em andamento é interrompido.

## Ponteiro parado

Enquanto o painel é dono do toque, `PointerHold` separa o ponteiro do trackpad. Uma trava de segurança solta o ponteiro depois de 1 segundo sem toque, conferida a cada 0,25 segundo. Ele também é solto quando o monitor para ou quando o macOS interrompe a captura. O mesmo mecanismo segura o ponteiro nos [gestos com o mouse](mouse-gestures.md).

## Cliques

Um clique retido no botão para baixo também é retido no botão para cima, para nenhum app receber só a metade. Cliques que passam com o painel aberto perdem os modificadores de ativação. Eventos criados pelo próprio Trackdeck levam uma marca e são ignorados pela captura.

## Testes

Veja `ContactDecoderTests.swift`, `FrameDeliveryTests.swift` e `InputTests.swift` em `Tests/TrackdeckSystemTests`.
