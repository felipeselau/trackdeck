# Lançar pelo GitHub, sem conta paga da Apple

Um push de tag `v0.1.0` testa, assina, monta o `.dmg` e cria um rascunho de release. Você revisa e publica o rascunho no GitHub.

## Uma vez só

Crie o certificado em uma pasta fora do repositório e guarde uma cópia segura. O script também salva os dois segredos no GitHub:

```bash
scripts/make-signing-certificate.sh ~/signing-trackpad
```

O certificado é autoassinado. Ele não tira o aviso do macOS, mas mantém a mesma identidade em todas as versões. Sem isso, o macOS trata cada versão como um app novo e pede a permissão de Acessibilidade outra vez. Se perder o certificado, todos terão de permitir de novo.

## A cada versão

1. Mude `CFBundleShortVersionString` e `CFBundleVersion` em `Resources/Info.plist` e faça commit.
2. Crie e envie a tag com o mesmo número.

## O que a pessoa vê ao instalar

O app não é notarizado, então o macOS bloqueia a primeira abertura. Ela precisa ir em Ajustes do Sistema > Privacidade e Segurança e clicar em Abrir Mesmo Assim. O texto de `docs/INSTALL.md` explica isso e entra sozinho no rascunho. Só a conta paga da Apple (US$ 99 por ano) remove esse passo; o caminho está em `scripts/release.sh --help`.

O `.dmg` atual é só para Apple Silicon.
