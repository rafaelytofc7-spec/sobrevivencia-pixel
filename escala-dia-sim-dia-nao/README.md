# DiaSim — Escala Dia Sim Dia Não

**DiaSim** é o nome do aplicativo Android pessoal para acompanhar escala alternada de trabalho e folga,
com calendário, feriados nacionais, marcações de troca/extra/falta/acordo,
bater ponto com digital ou PIN e notificação de lembrete nos dias de trabalho.
Funciona sem internet e os dados ficam só no celular.

- Pacote: `br.com.hortifruti.escala`
- Versão atual: ver `VERSION.txt`
- Android mínimo: 8.0 (API 26)

## Baixar e instalar no celular

Quando a automação estiver ativa (ver abaixo), cada atualização gera uma
Release neste repositório com o arquivo `.apk` pronto:

1. Abra a aba **Releases** do repositório no celular.
2. Baixe o arquivo `Escala-DiaSim-vX.Y.apk` da versão mais nova.
3. Toque no arquivo baixado e confirme a instalação. O Android pode pedir
   permissão para instalar de fonte desconhecida; é normal para APK fora da
   Play Store.
4. Se o aplicativo já estiver instalado e a assinatura for a mesma, ele
   atualiza por cima mantendo a escala, as marcações e os pontos.

## Ativar a automação que gera o APK (uma vez só)

O aplicativo do Muse não tem permissão para criar arquivos de workflow neste
repositório, então este passo é manual, uma única vez:

1. Copie todo o conteúdo de `automacao-workflow.yml.txt` (nesta pasta).
2. No repositório, clique em **Add file → Create new file**.
3. Nomeie o arquivo exatamente `.github/workflows/escala-dia-sim-dia-nao.yml`.
4. Cole o conteúdo e clique em **Commit changes**.

A partir daí, toda vez que o código desta pasta mudar, o GitHub compila o APK
e publica uma Release nova automaticamente. Também dá para rodar na mão em
**Actions → Escala Dia Sim Dia Nao - gerar APK → Run workflow**.

### Assinatura e atualização por cima

Para o APK da Release atualizar por cima do já instalado sem perder dados,
ele precisa ser assinado com a mesma chave das versões anteriores. Essa chave
**não** fica no repositório (é pública). Ela vai como segredo do GitHub:

1. No repositório: **Settings → Secrets and variables → Actions → New
   repository secret**.
2. Nome: `ESCALA_KEYSTORE_BASE64`. Valor: o arquivo da chave convertido para
   base64 (peça o arquivo ao Muse em conversa privada; nunca cole a chave
   num arquivo do repositório).
3. Se a senha da chave não for `android`, crie também o segredo
   `ESCALA_KEYSTORE_PASS` e passe ele para o passo de compilação.

Sem esse segredo, a automação assina com uma chave de teste nova: o APK
instala do zero, mas o Android recusa atualizar por cima da versão instalada
(seria preciso desinstalar antes, perdendo os dados salvos).

## Código

- `app/src/br/com/hortifruti/escala/` — código Java (sem Gradle)
- `app/AndroidManifest.xml` — permissões: notificações, digital, iniciar ao
  ligar o aparelho e alarme exato. Sem permissão de internet.
- `tools/build_apk.sh` — compila e assina o APK (JDK 17+ e Android SDK 34)
- `tools/gerar_icone.py` — gera os ícones PNG na hora da compilação
- `VERSION.txt` — versão atual; suba o número a cada atualização e ajuste
  `versionCode`/`versionName` no `AndroidManifest.xml`
- `banco-de-dados/diasim.sql` — esquema SQLite do DiaSim; o aplicativo grava
  os dados nesse banco (`diasim.db`) a cada abertura, migrando o que já existe
  sem apagar nada
