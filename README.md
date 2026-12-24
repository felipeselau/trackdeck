# Orla

Segure uma tecla e o trackpad vira um painel de controle. Solte e ele volta a ser um trackpad.

- Bordas: controles deslizantes. O padrão é brilho à esquerda e volume à direita.
- Alto: de 1 a 8 botões. O padrão é faixa anterior, tocar ou pausar e próxima faixa.
- Meio: desenhos de um traço que você ensina, cada um com uma ação.

A tecla padrão é ⌘ direita. O macOS precisa da permissão Acessibilidade para a Orla.

## Desenvolvimento

```bash
scripts/bundle.sh
scripts/test.sh
```

`dist/Orla.app/Contents/MacOS/Orla --demo` mostra o painel com toques simulados, sem executar ações.

Veja `docs/CONTRACT.md` para a arquitetura, `DESIGN.md` para o visual e `docs/LAUNCH.md` para mercado, preço e lançamento.
