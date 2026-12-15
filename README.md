# H-ECO

Aplicação para consultar os contentores, ver o seu estado e registar ocorrências.

## O que é preciso instalar

- [Git](https://git-scm.com/downloads)
- [Node.js LTS](https://nodejs.org/)
- [Flutter](https://docs.flutter.dev/get-started/install)
- [MySQL 8](https://dev.mysql.com/downloads/mysql/)
- [Google Chrome](https://www.google.com/chrome/)

Para Android, instala também o [Android Studio](https://developer.android.com/studio).

Para iOS, precisas de um Mac com [Xcode](https://developer.apple.com/xcode/). Não é possível compilar a aplicação iOS no Windows.

Depois de instalar o Flutter, abre o Terminal ou PowerShell e executa:

```bash
flutter doctor
```

Resolve os problemas indicados antes de continuar.

## 1. Abrir o projeto

Descarrega o projeto do GitHub ou clona o repositório.

Abre a pasta `g08-H-ECO`. Deves encontrar estas pastas e ficheiros:

- `heco/`
- `heco-backend/`
- `h_eco-moscavide.sql`

## 2. Criar a base de dados

Abre o MySQL Workbench e liga-te ao teu servidor MySQL.

1. Abre `h_eco-moscavide.sql`.
2. Executa o script com o botão do raio.
3. Confirma que a base de dados `heco` foi criada.

**Atenção:** o script apaga e volta a criar a base de dados `heco`. Não o executes se tiveres dados que queiras manter.

## 3. Preparar e iniciar o backend

Abre um Terminal ou PowerShell na pasta principal do projeto:

```bash
cd heco-backend
npm install
```

O ficheiro `.env` já está incluído no projeto. Abre-o e confirma os dados da tua instalação do MySQL, principalmente:

- `DB_USER`
- `DB_PASSWORD`

Se necessário, confirma também `DB_HOST`, `DB_PORT` e `DB_NAME`.

Depois inicia o servidor:

```bash
npm start
```

Deixa este Terminal aberto enquanto utilizas a aplicação. O backend fica disponível na porta `3000`.

## 4. Correr no computador (Windows ou macOS)

Abre um segundo Terminal ou PowerShell na pasta principal do projeto:

```bash
cd heco
flutter pub get
flutter run -d chrome
```

A aplicação abre no Google Chrome.

Mantém o backend aberto no outro Terminal.

## 5. Correr em Android

Instala o Android Studio e configura o Android SDK.

Liga o telemóvel ao computador ou utiliza a opção de depuração sem fios. Confirma que aparece na lista:

```bash
flutter devices
```

Depois de o dispositivo estar ligado ao ADB, executa:

```bash
adb reverse tcp:3000 tcp:3000
```

Entra na pasta da aplicação e inicia-a:

```bash
cd heco
flutter run -d ID_DO_TELEMOVEL
```

Substitui `ID_DO_TELEMOVEL` pelo identificador apresentado por `flutter devices`.

Se voltares a ligar o telemóvel ao ADB, executa novamente o comando `adb reverse`.

## 6. Correr em iOS

**É necessário um Mac com Xcode instalado.**

Abre o simulador do iPhone no Xcode ou liga um iPhone ao Mac.

Confirma que aparece na lista:

```bash
flutter devices
```

Para iniciar a aplicação no simulador:

```bash
cd heco
flutter run -d ID_DO_SIMULADOR
```

Substitui `ID_DO_SIMULADOR` pelo identificador apresentado por `flutter devices`.

Se estiveres a utilizar um iPhone real, liga-o à mesma rede Wi-Fi do Mac. Nesse caso, o endereço `localhost` não funciona para chegar ao backend: tens de usar o endereço IP local do Mac.

```bash
flutter run -d ID_DO_IPHONE --dart-define=API_URL=http://IP_DO_MAC:3000/api
```

Substitui os dois valores pelos dados do teu dispositivo e do teu Mac.

## Algumas notas

- O backend tem de estar ligado sempre que utilizas a aplicação.
- O endereço da API está definido em `heco/lib/app/config.dart`. Por defeito, é `http://localhost:3000/api`.
- As chaves do Google Maps já estão nos ficheiros de configuração do projeto.
- Em `heco/android/local.properties`, mantém `MAPS_API_KEY`. Os caminhos do Android SDK e do Flutter têm de corresponder às instalações de cada computador.
- No iOS, a chave do Google Maps está em `heco/ios/Runner/Info.plist`.
- No Chrome, a chave do Google Maps está em `heco/web/index.html`.
