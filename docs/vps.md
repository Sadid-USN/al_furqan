# Al-Furqan на VPS

## Проверка на Mac

Запустите Docker Desktop. Из корня проекта с установленными Flutter, Node.js 24 и заполненным server/.env выполните `./server/deploy/check.sh`. Нужны Production credentials и QF_SCOPES. Проверка обращается к Quran Foundation через локальный Docker. Она не изменяет текущий APK и проброс USB.

Скрипт поднимает отдельный проект Compose на 127.0.0.1 с портами 18081 и 18445, проверяет закрытые маршруты, подстановку ключа и 114 сур через Flutter. Тестовый корневой сертификат используется только проверяющими клиентами. После проверки скрипт удаляет свой проект, том сертификатов и временные файлы.

## Первый запуск на отдельном VPS

Подготовьте Linux с Docker Engine и Compose v2, проверенный SSH-доступ и публичный IPv4. Можно использовать этот IPv4 напрямую или указать доменное имя с записью A на VPS. Для IPv4 конфигуратор выбирает профиль [shortlived Let’s Encrypt](https://letsencrypt.org/2026/01/15/6day-and-ip-general-availability). Caddy автоматически продлевает сертификат. Проверьте его обновление до истечения первых 160 часов. При смене IP пересоберите клиент с новым адресом. Входящие TCP 80 и 443 нужны Caddy для [автоматического HTTPS](https://caddyserver.com/docs/automatic-https). Порт 8080 не публикуется. Этот вариант рассчитан на прямое подключение к VPS без внешнего прокси. Если 80 или 443 уже заняты, используйте существующий вариант с nginx из [контракта](quran_foundation_contract.md).

Для закрытого тестирования разрешены только указанные IPv4 клиентов. Это внешний адрес сети телефона или адрес устройства в VPN, видимый Caddy. При смене адреса обновите READER_CLIENTS в site.env и повторите команду Compose. Для постоянного доступа из разных сетей предпочтителен VPN со стабильным адресом. Публичный выпуск требует отдельного решения по контролю доступа.

Скопируйте на VPS только необходимые файлы из server в /opt/alfurqan. Команды ниже предполагают, что SSH-алиас alfurqan уже настроен, а пользователь имеет права на каталоги и Docker. Для первого запуска каталоги назначения должны быть свободны. Подставьте собственный домен или IP сервера и разрешённый адрес клиента вместо примеров.

```sh
cd server
ssh alfurqan 'umask 077 && mkdir /opt/alfurqan'
scp .dockerignore Dockerfile package.json package-lock.json tsconfig.json *.ts Caddyfile compose.https.yaml alfurqan:/opt/alfurqan/
(
  set -eu
  umask 077
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  node --env-file=.env deploy/configure.mjs "$work/al-furqan" reader.example.org 192.0.2.10
  ssh alfurqan 'umask 077 && mkdir /etc/al-furqan'
  scp -p "$work/al-furqan/"* alfurqan:/etc/al-furqan/
)
```

Не продолжайте при ошибке копирования. Ключ шлюза генерируется отдельно от OAuth. Не публикуйте файлы /etc/al-furqan, вывод docker inspect и docker compose config с секретами. Не удаляйте постоянный том Caddy при обновлении.

На VPS из /opt/alfurqan выполните

```sh
docker compose --env-file /etc/al-furqan/site.env -f compose.https.yaml up -d --build --wait
```

Проверьте с разрешённого адреса на Mac из корня проекта. Из другой сети каталог должен вернуть 403. При успешной проверке соберите приложение с тем же HTTPS-адресом.

```sh
url=https://reader.example.org/reader/production/
flutter test tool/reader_https_test.dart --dart-define=READER_URL="$url"
flutter build apk --release --build-number=3 --dart-define=READER_URL="$url"
flutter build ios --release --dart-define=READER_URL="$url"
```

При смене адреса backend клиент использует отдельный кэш источника. Проверьте первую загрузку, выбранные издания и чтеца до перехода в авиарежим.
