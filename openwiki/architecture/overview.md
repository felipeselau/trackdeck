---
type: architecture
title: Arquitetura
description: Módulos do Trackdeck, modos de abertura e o caminho de um toque até a ação.
tags: [architecture, modules]
verified:
  - by: openwiki/0.11.0
    at: 2026-12-24T16:20:24.141Z
sources:
  - id: openwiki-source-16a6a536c0a5303df5e05c6c
    resource: repo://Package.swift
  - id: openwiki-source-ae253eeca3f00829804eb163
    resource: repo://Sources/Trackdeck/App/AppDelegate.swift
  - id: openwiki-source-7c40917ca667e34dd6f0026b
    resource: repo://Sources/Trackdeck/App/LaunchMode.swift
  - id: openwiki-source-38f97978d0191dc65c8a87ce
    resource: repo://Sources/Trackdeck/Session/PadPerformer.swift
  - id: openwiki-source-fdaabbfbf79f0e0fec03111e
    resource: repo://Sources/Trackdeck/Session/PadSession.swift
generated: { by: "claude-code", at: "2026-12-24T16:20:24.141Z" }
---

# Arquitetura

O Trackdeck tem três módulos Swift, sem bibliotecas de terceiros:

| Módulo | Papel | Depende de |
| --- | --- | --- |
| `TrackdeckCore` | Regras puras: zonas, gestos, reconhecimento de desenhos, configuração | nenhum |
| `TrackdeckSystem` | Conversa com o macOS: toques, teclado, ponteiro, ações | `TrackdeckCore` |
| `Trackdeck` | App: sessão, janelas, indicador, textos | os dois |

`AppDelegate` monta as peças. No uso normal, `PadSession` recebe um `MultitouchTouchSource`, um `InputMonitor` e um `ActionRunner`. Na demonstração, recebe toques roteirizados e um executor de treino que não altera o Mac.

## Caminho de um toque

1. `InputMonitor` avisa que as teclas mudaram, e [a ativação](../concepts/activation.md) decide se o painel abre.
2. `PadSession.begin` escolhe o layout, mostra o indicador e liga a [leitura do trackpad](../concepts/touch-input.md).
3. Cada quadro passa pelo `GestureEngine`, que devolve [eventos](../concepts/gestures.md).
4. A sessão transforma os eventos em [ações](../concepts/actions.md) e atualiza `PadLive`, o estado que a interface desenha.

O arraste com o mouse segue outro caminho, descrito em [Gestos com o mouse](../concepts/mouse-gestures.md).

## Modos de abertura

O executável aceita `--demo`, `--snapshot <pasta>`, `--film <pasta>`, `--icon <pasta>` e `--identity <pasta>`. Sem argumentos, abre o app normal.

As assinaturas entre módulos estão em `docs/CONTRACT.md`, e o visual, em `DESIGN.md`.
