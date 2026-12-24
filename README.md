# Trackdeck

Segure uma tecla e o trackpad vira um painel de controle. Solte e ele volta a ser um trackpad.

[![Painel do Trackdeck com um dedo desenhando o infinito, a tecla ⌘ pressionada e a frase "Desenhe uma forma que você ensinou."](docs/media/trackdeck-pt.jpg)](https://felipeselau.github.io/trackdeck/media/trackdeck-pt.mp4)

[Assista ao vídeo (18 segundos, sem som)](https://felipeselau.github.io/trackdeck/media/trackdeck-pt.mp4)

- Bordas: controles deslizantes. O padrão é brilho à esquerda e volume à direita.
- Alto: de 1 a 8 botões. O padrão é faixa anterior, tocar ou pausar e próxima faixa.
- Meio: desenhos de um traço que você ensina, cada um com uma ação.

A tecla padrão é ⌘ direita. O macOS precisa da permissão Acessibilidade para o Trackdeck.

## Baixar

Veja o painel funcionando na [página do Trackdeck](https://felipeselau.github.io/trackdeck/).

[Baixe a versão mais recente](https://github.com/felipeselau/trackdeck/releases/latest). É grátis, para macOS 14 ou mais novo em Macs com chip Apple. O macOS bloqueia a primeira abertura; os passos para liberar estão em [`docs/INSTALL.md`](docs/INSTALL.md).

## Desenvolvimento

```bash
scripts/bundle.sh
scripts/test.sh
```

Comece por [`openwiki/quickstart.md`](openwiki/quickstart.md). As assinaturas entre módulos estão em `docs/CONTRACT.md` e o visual, em `DESIGN.md`.

## Licença

© 2026 Luiz Felipe Scheffer Selau. **Todos os direitos reservados.** O código está público apenas para consulta; não há licença para copiar, modificar, distribuir ou usar comercialmente sem autorização por escrito. Veja [`LICENSE`](LICENSE).
