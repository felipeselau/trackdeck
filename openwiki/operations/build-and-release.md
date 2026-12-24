---
type: operations
title: Compilar, testar e lançar
description: Scripts locais, identidade do app, imagens de teste e geração do .dmg no GitHub.
tags: [build, release, testing]
verified:
  - by: openwiki/0.11.0
    at: 2026-12-24T18:39:35.115Z
sources:
  - id: openwiki-source-5f219f204b3e870beec929d9
    resource: repo://.github/workflows/pages.yml
  - id: openwiki-source-d46b970f04b7499bf52020a6
    resource: repo://.github/workflows/pictures.yml
  - id: openwiki-source-4d1d392666be6dfdd7a91a2e
    resource: repo://.github/workflows/release.yml
  - id: openwiki-source-076e33a1f88a1c927a772c19
    resource: repo://identity.env
  - id: openwiki-source-16a6a536c0a5303df5e05c6c
    resource: repo://Package.swift
  - id: openwiki-source-cb0f48698229910e3c22e879
    resource: repo://scripts/bundle.sh
  - id: openwiki-source-fab6ce922a31ace89d46ff17
    resource: repo://Sources/Trackdeck/Snapshot/FilmDelegate.swift
  - id: openwiki-source-cb5ef5effdd063633ae06f7a
    resource: repo://Sources/Trackdeck/Snapshot/SnapshotDelegate.swift
  - id: openwiki-source-3549f7fef7fc94afa1c2527b
    resource: repo://Sources/Trackdeck/Snapshot/SnapshotOptions.swift
generated: { by: "claude-code", at: "2026-12-24T18:39:35.115Z" }
---

# Compilar, testar e lançar

| Tarefa | Comando |
| --- | --- |
| Testar | `scripts/test.sh` |
| Montar e assinar o app | `scripts/bundle.sh` |
| Gerar o `.dmg` | `scripts/dmg.sh` |
| Refazer o ícone | `scripts/icon.sh` |
| Gerar imagens das telas | `Trackdeck --snapshot <pasta>` |
| Gravar o painel em quadros | `Trackdeck --film <pasta>` |

O app exige macOS 14 ou mais novo.

## Identidade

`identity.env` guarda o nome, o bundle id e a pasta de ajustes. `bundle.sh` grava esses valores no app. Trocar o bundle id faz o macOS tratar o app como novo; veja `docs/IDENTITY.md`.

## Assinatura

`bundle.sh` usa `APP_SIGN_IDENTITY` ou, se ela faltar, o certificado "Apple Development" do Mac. Sem nenhum, assina de forma provisória, e o macOS pede Acessibilidade outra vez a cada compilação.

## Imagens das telas

O modo `--snapshot` gera PNGs em inglês e português, nos visuais claro, escuro e de alto contraste. As opções `-snapshotOnly`, `-snapshotLook` e `-snapshotLanguage` reduzem o conjunto. `-snapshotScale 6` aumenta só as imagens do painel, que saem com 2 pixels por ponto em telas Retina, até 8. Os nomes dos apps seguem o idioma da imagem, não o do Mac.

As janelas de `--snapshot` e `--film` ficam por baixo do papel de parede e não aparecem na tela. O fluxo **Pictures**, iniciado à mão no GitHub, monta o app, cria uma tela Retina virtual, gera as imagens lá e as guarda por 7 dias.

## Gravação do painel

O modo `--film` grava a demonstração do painel a 60 quadros por segundo, em uma pasta para cada idioma e visual claro ou escuro. Cada quadro é um PNG com fundo transparente; sem nada atrás, o vidro sai em cor lisa. `film.json` lista os quadros com o tempo e a posição do dedo: `x` e `y` vão de 0 a 1 a partir do canto inferior esquerdo do trackpad, e `pixelX` e `pixelY` contam do canto superior esquerdo da imagem. Sem dedo, `finger` não aparece.

`-filmStyle line` grava a versão de uma linha. As opções `-snapshotLook`, `-snapshotLanguage` e `-snapshotScale` também valem aqui.

## Lançamento

Uma tag `v*` precisa ter o mesmo número da versão em `Resources/Info.plist`. O GitHub testa, assina, monta o `.dmg` e cria um **rascunho** com os passos de `docs/INSTALL.md`; publicar é um passo manual. Iniciado à mão, sem tag, o fluxo só guarda o `.dmg` por 7 dias. O passo a passo está em `docs/RELEASING.md`.

## Página

A pasta `site/` é a página pública, sem etapa de compilação: português em `site/index.html`, inglês em `site/en/index.html`, com o mesmo `style.css` e o mesmo `pad.js`. Um texto alterado em um idioma precisa ser alterado no outro. Um envio para `main` que mexe em `site/` publica a página no GitHub Pages pelo fluxo **Pages**.
