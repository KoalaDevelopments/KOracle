# KOracle

Compartilhe a tela com os amigos, no estilo do "Go Live" do Discord. App em
Flutter para Windows e macOS, com o
[KOracleEngine](https://github.com/KoalaDevelopments/KOracleEngine) por baixo
e o LiveKit como servidor de mídia.

## Rodar

```bash
flutter pub get
flutter run -d macos --dart-define=KORACLE_SERVER_URL=https://koracle-server.<subdomínio>.workers.dev
```

`KORACLE_SERVER_URL` é a API do KOracle
([KOracleServer](https://github.com/KoalaDevelopments/KOracleServer)), que cria
os códigos de sala e entrega os tokens do LiveKit. Sem ele, o app usa
`http://localhost:8787`, o `npm run dev` do KOracleServer.

## Entrar numa sala

- **Criar sala:** digite seu nome e clique em "Criar sala". O código
  `XXXX-XXXX` aparece no topo da sala, e "Copiar convite" copia o link
  `https://<api>/j/XXXX-XXXX` para colar no chat.
- **Entrar:** digite o nome e o código (ou cole o link do convite).
- **Link:** `koracle://join/XXXX-XXXX` abre o app com o código preenchido. No
  Windows, o app registra o protocolo na primeira vez que abre; com o app já
  aberto, o link vai para a janela existente.

O app lembra o último nome e código.

## Gates

```bash
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
```
