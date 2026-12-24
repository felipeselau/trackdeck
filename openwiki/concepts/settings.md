---
type: concept
title: Configuração e layouts
description: Onde os ajustes ficam, como são salvos e o que protege arquivos danificados e layouts importados.
tags: [settings, layouts, storage]
verified:
  - by: openwiki/0.11.0
    at: 2026-12-24T21:19:57.980Z
sources:
  - id: openwiki-source-076e33a1f88a1c927a772c19
    resource: repo://identity.env
  - id: openwiki-source-942e459adbfaa8a17aaa00f4
    resource: repo://Sources/Trackdeck/Actions/MouseText.swift
  - id: openwiki-source-ae253eeca3f00829804eb163
    resource: repo://Sources/Trackdeck/App/AppDelegate.swift
  - id: openwiki-source-8e50bf5b1abd6f73bc7b73bb
    resource: repo://Sources/Trackdeck/Session/SettingsModel.swift
  - id: openwiki-source-a5da5fa0896c0c7bab2f18f4
    resource: repo://Sources/Trackdeck/Settings/ImportReview.swift
  - id: openwiki-source-104e910b69f261cf4fdde2e9
    resource: repo://Sources/TrackdeckCore/Catalog.swift
  - id: openwiki-source-2107b547785fe84ce01e570c
    resource: repo://Sources/TrackdeckCore/Configuration.swift
  - id: openwiki-source-d7fbe0f2cf1027948d8bfde9
    resource: repo://Sources/TrackdeckCore/ConfigurationStore.swift
  - id: openwiki-source-da5b3071121dc2e3c1739c08
    resource: repo://Sources/TrackdeckCore/LayoutFile.swift
  - id: openwiki-source-64508b4c46bff63f0e5c4e41
    resource: repo://Sources/TrackdeckCore/SettingsMigration.swift
generated: { by: "claude-code", at: "2026-12-24T21:19:57.980Z" }
---

# Configuração e layouts

Os ajustes ficam em `~/Library/Application Support/Trackdeck/configuration.json`. O nome da pasta vem de `identity.env`.

## Layout por app

Há um layout base e layouts por app, escolhidos pelo bundle id do app em uso. Sem um específico, vale o base.

Os [gestos com o mouse](mouse-gestures.md) são um conjunto único, válido em todos os apps, menos nos da lista de exceções. Arquivos salvos antes desse recurso recebem o padrão.

## Salvamento

`SettingsModel` guarda cada mudança em memória e grava 400 ms depois da última, com escrita atômica. Ao sair, grava o que falta e pergunta antes de fechar se não conseguir. Mudanças de layout e de mouse podem ser desfeitas; preferências gerais não entram no desfazer.

## Arquivo ilegível

Um arquivo ilegível, ou de uma versão mais nova, é renomeado para `configuration-unreadable-….json`. O app segue com a configuração inicial e não apaga nada.

## Migração do nome antigo

Na primeira abertura, `SettingsMigration` **copia** a configuração da pasta `Orla` se a pasta nova ainda não existir. A antiga fica intacta.

## Layouts importados

Um arquivo de layout é tratado como não confiável:

- limite de 5 MB, e de quantidades e tamanhos internos;
- links com os esquemas `file`, `javascript`, `data` e `vbscript` são recusados;
- caracteres invisíveis são removidos dos nomes e recusados em links e caminhos;
- o layout recebe identificadores novos;
- a tela de revisão mostra as ações sensíveis, como teclas, textos, arquivos, links e atalhos.

O formato atual é `trackdeck-layout`. O antigo, `orla-layout`, ainda é aceito.

## Testes

`ConfigurationStoreTests.swift` e `SettingsMigrationTests.swift` em `Tests/TrackdeckCoreTests`, e `SettingsModelTests.swift` em `Tests/TrackdeckTests`.
