---
type: concept
title: Gestos com o mouse
description: Como segurar um botão ou a tecla e arrastar o mouse executa ações, e como o app separa mouse de trackpad.
tags: [mouse, gestures, pointer]
verified:
  - by: openwiki/0.11.0
    at: 2026-12-24T21:42:16.591Z
sources:
  - id: openwiki-source-ae253eeca3f00829804eb163
    resource: repo://Sources/Trackdeck/App/AppDelegate.swift
  - id: openwiki-source-05a8187e85f36dbdb60d4dac
    resource: repo://Sources/Trackdeck/Onboarding/OnboardingFlow.swift
  - id: openwiki-source-c2d125256410b2a6054ae3b9
    resource: repo://Sources/Trackdeck/Onboarding/OnboardingView.swift
  - id: openwiki-source-6cf7ebd1a0eb1e987922e16e
    resource: repo://Sources/Trackdeck/Session/PadSession%2BInput.swift
  - id: openwiki-source-61f865771912e7b63c194abf
    resource: repo://Sources/Trackdeck/Session/PadSession%2BMouse.swift
  - id: openwiki-source-dea87c4e53b2944e99d57992
    resource: repo://Sources/Trackdeck/Session/PadSession%2BTouch.swift
  - id: openwiki-source-a9e3acae0dcfd3e781f7fe81
    resource: repo://Sources/Trackdeck/Settings/MouseEditor.swift
  - id: openwiki-source-7741243a51cb9caae7344565
    resource: repo://Sources/TrackdeckCore/DragEngine.swift
  - id: openwiki-source-7451b8bfb842bbb0f80a8677
    resource: repo://Sources/TrackdeckCore/MouseGestures.swift
  - id: openwiki-source-3837d691e316871362e28b89
    resource: repo://Sources/TrackdeckSystem/Input/InputMonitor.swift
  - id: openwiki-source-5e022b258e79b789971b7cd9
    resource: repo://Sources/TrackdeckSystem/Input/MotionOrigin.swift
generated: { by: "claude-code", at: "2026-12-24T21:42:16.591Z" }
---

# Gestos com o mouse

A pessoa segura um botão do mouse, ou a [tecla de ativação](activation.md), e arrasta para um de quatro lados. Cada lado executa uma [ação](actions.md).

O recurso ainda não foi testado com um mouse real. Que o botão do polegar do MX Master 3S chega ao macOS como botão 5 é uma suposição.

## Padrão para qualquer mouse

Valem quatro botões, e basta segurar um deles: roda (2), Voltar (3), Avançar (4) e polegar (5). Um mouse sem algum deles usa os outros.

| Gesto | Ação |
| --- | --- |
| Para cima | Mission Control |
| Para baixo | Janelas do app |
| Esquerda e direita | Mesa ao lado |
| Clique simples | O clique comum do botão, enviado ao soltar |

Arrastar com um desses botões deixa de funcionar nos outros apps, como mover a tela com a roda em programas de desenho. Para devolver o botão, desmarque-o nos Ajustes ou inclua o app nas exceções.

Só os botões 2 a 31 podem ser escolhidos, então os cliques esquerdo e direito nunca são capturados.

## Preset do MX Master 3S

Usa só o botão 5, e o clique simples abre o Mission Control. Trocar de preset mantém os gestos ligados ou desligados, o uso da tecla, as exceções e a sensibilidade.

## Apps de exceção

Com um app da lista na frente, o Trackdeck deixa o mouse em paz: os botões chegam ao app e a tecla abre só o painel do trackpad. Vale o app da frente, não o que está sob o ponteiro.

## Primeira abertura

O último passo das boas-vindas mostra os quatro lados e permite desligar os gestos. Quem já concluiu as boas-vindas em uma versão anterior não vê esse passo.

## Regras do arraste

- A ação dispara com 40 pontos de movimento, uma vez por arraste. A sensibilidade nos Ajustes vai de 0,5 a 2 e divide essa distância: de 80 a 20 pontos. Uma pausa de mais de 0,25 segundo permite outro.
- O lado precisa ser claro: um eixo com pelo menos 1,5 vez o outro. Uma diagonal não dispara nada.
- Movimento de até 4 pontos conta como tremor. Soltar o botão assim, em menos de 0,5 segundo, é um clique.
- O guia na tela aparece após 0,25 segundo com o botão pressionado, se nada tiver disparado.

## Mouse ou trackpad

Com a tecla pressionada, `MotionOrigin` trata como trackpad o movimento marcado pelo macOS como toque, ou que chega até 0,15 segundo depois de um toque ou do início da escuta. O resto é mouse. Um dedo no trackpad traz o painel de volta.

## Segurança do ponteiro

O ponteiro fica parado durante o arraste. Se o botão nunca for solto, o gesto é cancelado no primeiro movimento após 5 segundos. Ele também é cancelado quando o monitor para ou o macOS interrompe a captura.

## Testes

`MouseGestureTests.swift`, `MotionOriginTests.swift`, `MouseSessionTests.swift` e `MouseEventTests.swift`, em `Tests`. Nenhum deles envia eventos ao sistema.

`scripts/simulate-mouse.swift` testa o app aberto com eventos simulados. Ele move o ponteiro, abre o Mission Control e troca de mesa. Precisa da permissão de Acessibilidade e da tela desbloqueada.
