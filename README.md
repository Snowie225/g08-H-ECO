# H-ECO

## 1. Instalar os programas necessários

Instale no macOS ou no Windows:

- [Git](https://git-scm.com/downloads)
- [Node.js](https://nodejs.org/) 18 ou superior
- [Flutter](https://docs.flutter.dev/get-started/install)
- [MySQL 8](https://dev.mysql.com/downloads/)
- Google Chrome

Depois de instalar Flutter, execute `flutter doctor` e resolva os problemas indicados.

## 2. Obter o projecto

Clone o repositório ou descarregue-o do GitHub. Abra o Terminal (macOS) ou PowerShell (Windows) na pasta principal, onde estão `heco`, `heco-backend` e `h_eco-moscavide.sql`.

## 3. Criar a base de dados

Abra `h_eco-moscavide.sql` no MySQL Workbench e execute o script. Também pode importar pelo Terminal:

macOS:

```bash
mysql -u root -p < h_eco-moscavide.sql
```

Windows PowerShell:

```powershell
cmd /c "mysql -u root -p < h_eco-moscavide.sql"
```

O script apaga e recria a base de dados `heco`. Não o execute numa base de dados com informação que queira manter.

## 4. Configurar o backend

Crie `heco-backend/.env` a partir de `heco-backend/.env.example`.

macOS:

```bash
cp heco-backend/.env.example heco-backend/.env
```

Windows PowerShell:

```powershell
Copy-Item heco-backend/.env.example heco-backend/.env
```

Abra **`.env`**, não `.env.example`, e preencha apenas os valores necessários:

- `DB_USER` e `DB_PASSWORD`: utilizador e palavra-passe do seu MySQL.
- `DB_HOST`, `DB_PORT` e `DB_NAME`: altere apenas se a sua instalação usar outros valores.
- `SEGREDO_TOKEN`: coloque um texto aleatório longo.
- `GOOGLE_MAPS_ROUTES_API_KEY`: coloque uma chave de servidor com a Routes API activa.

`DISTANCIA_MAXIMA_M=50` limita a distância permitida nos reportes. Para testar reportes a partir de casa, altere **no `.env`** para `DISTANCIA_MAXIMA_M=99999999`. Antes de uma utilização real, volte a colocar um limite adequado.

O `.env` contém credenciais e não deve ser enviado para o GitHub. A pasta `uploads` é criada pelo backend quando é necessário guardar fotografias.

## 5. Configurar as chaves do Google Maps

Use chaves separadas e com restrições adequadas:

- **Routes API:** chave de servidor em `GOOGLE_MAPS_ROUTES_API_KEY` no `heco-backend/.env`.
- **Google Maps no Chrome:** em `heco/web/index.html`, substitua `COLOCA_A_TUA_CHAVE_GOOGLE_MAPS_WEB` pela chave de browser. Restrinja-a aos endereços web usados e à Maps JavaScript API.
- **Android:** acrescente `MAPS_API_KEY=...` ao ficheiro local `heco/android/local.properties`.
- **iOS:** substitua `COLOCAR_AQUI_A_CHAVE_GOOGLE_MAPS_IOS` em `heco/ios/Runner/Info.plist` pela chave iOS.

Não use a chave de servidor no código Flutter ou no browser. Não envie chaves reais para o GitHub.

## 6. Instalar as dependências

Abra um Terminal ou PowerShell na pasta principal do projecto.

macOS:

```bash
cd heco-backend
npm install
cd ../heco
flutter pub get
cd ..
```

Windows PowerShell:

```powershell
Set-Location heco-backend
npm install
Set-Location ..\heco
flutter pub get
Set-Location ..
```

O `flutter pub get` cria `heco/pubspec.lock` caso ainda não exista. Mantenha esse ficheiro no GitHub para que todos instalem as mesmas versões das dependências.

## 7. Iniciar o backend e a aplicação no Chrome

Execute a partir da pasta principal do projecto.

macOS:

```bash
(cd heco-backend && npm start) & (cd heco && flutter run -d chrome)
```

Windows PowerShell:

```powershell
Start-Process powershell -WorkingDirectory "$PWD\heco-backend" -ArgumentList '-NoExit', '-Command', 'npm start'
Set-Location heco
flutter run -d chrome
```

O backend fica disponível na porta `3000`. Para parar o Flutter, prima `q` no Terminal onde está a aplicação. Feche também a janela do backend.

## 8. Usar a aplicação num telemóvel ou noutra rede

`heco/lib/app/config.dart` usa uma única variável: `API_URL`. Por defeito, é `http://localhost:3000/api`, adequado ao Chrome no mesmo computador e a simuladores. Não é necessário adicionar IPs de Wi-Fi ao código.

Num Android ligado por USB ao computador, pode encaminhar a porta e manter o endereço por defeito:

```bash
adb reverse tcp:3000 tcp:3000
```

Para usar um telemóvel noutra rede, na universidade ou através de dados móveis, o backend tem de ter um endereço acessível pela Internet. Uma forma simples de testar é usar um túnel temporário.

1. Instale [Cloudflare Tunnel (`cloudflared`)](https://developers.cloudflare.com/cloudflare-one/connections/connect-apps/install-and-setup/installation/).
2. Com o backend a funcionar, abra outro Terminal ou PowerShell e execute:

```bash
cloudflared tunnel --url http://localhost:3000
```

1. Copie o endereço HTTPS `https://....trycloudflare.com` mostrado pelo comando.
2. Na pasta `heco`, inicie o Flutter com esse endereço, acrescentando `/api` e sem uma barra final.

macOS:

```bash
cd heco
flutter run -d ID_DO_TELEMOVEL --dart-define=API_URL=https://....trycloudflare.com/api
```

Windows PowerShell:

```powershell
Set-Location heco
flutter run -d ID_DO_TELEMOVEL --dart-define=API_URL=https://....trycloudflare.com/api
```

Substitua `ID_DO_TELEMOVEL` pelo identificador apresentado por `flutter devices` e o endereço pelo endereço real do túnel. Mantenha `cloudflared` e o backend abertos enquanto usa a aplicação. O endereço Quick Tunnel pode mudar quando o túnel é reiniciado.

Sem um servidor público, túnel ou VPN, não é possível ligar de forma fiável a um computador através de qualquer rede Wi-Fi ou de dados móveis. `localhost` refere-se sempre ao próprio dispositivo onde a aplicação está a correr.
