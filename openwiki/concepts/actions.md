---
type: concept
title: Ações
description: Como botões, controles e desenhos viram efeitos no macOS e quais limites protegem a pessoa.
tags: [actions, safety]
verified:
  - by: openwiki/0.11.0
    at: 2026-12-24T16:09:17.457Z
sources:
  - id: openwiki-source-104e910b69f261cf4fdde2e9
    resource: repo://Sources/TrackdeckCore/Catalog.swift
  - id: openwiki-source-24e61f2455965d75b3380bba
    resource: repo://Sources/TrackdeckSystem/Actions/ActionPlanner.swift
  - id: openwiki-source-1b08e6a06dba7a0a1f4f2b19
    resource: repo://Sources/TrackdeckSystem/Actions/ActionRunner.swift
  - id: openwiki-source-a8568a9d237e6787b3135612
    resource: repo://Sources/TrackdeckSystem/Actions/LevelControls.swift
  - id: openwiki-source-4cae4e1ea7263c49918b27ca
    resource: repo://Sources/TrackdeckSystem/Actions/LevelStepper.swift
generated: { by: "claude-code", at: "2026-12-24T16:09:17.457Z" }
---

# Ações

Uma ação passa por duas etapas. `ActionPlanner` transforma a escolha em um efeito, sem tocar no sistema, e `ActionRunner` executa. Por isso, o planejamento pode ser testado sozinho.

## Limites

- Um movimento rápido repete uma ação no máximo 12 vezes.
- Links só abrem com esquemas de uma lista fixa, como `https`, `mailto` e `spotify`. Um endereço sem esquema recebe `https://`, ou `http://` no caso de `localhost`.
- Arquivos precisam de caminho completo ou começar com `~`, e só abrem se existirem.
- Teclas modificadoras não podem ser gravadas como a tecla de uma ação.

## Volume e brilho

Controles deslizantes de volume, brilho e luz do teclado têm 16 passos. Cada passo parte do último valor pedido durante 1 segundo, para que o arredondamento do sistema não atrase o movimento. O brilho usa a biblioteca privada `DisplayServices`, e a luz do teclado, `CoreBrightness`. Se elas não estiverem disponíveis, o controle não faz nada.

## Planos alternativos

Bloquear a tela e comandos do Dock, como Mission Control, tentam primeiro o caminho direto. Se ele falhar, o app envia o atalho de teclado equivalente.

## Testes

`Tests/TrackdeckSystemTests/ActionTests.swift`.
