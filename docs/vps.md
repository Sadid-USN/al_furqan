# Al-Furqan на VPS

## Доступ и защита

Телефон обращается к Caddy по HTTPS. Caddy отдаёт публичные страницы /privacy и /support по GET и HEAD из каталога ../docs/release/site. Для API он принимает только GET на `/reader/production/*`, удаляет входные заголовки, передаёт контрольную точку синхронизации и сам ставит ключ шлюза и IP соединения. Порт 8080 доступен внутри Docker. Внешний прокси перед Caddy потребует отдельной настройки доверенных адресов. Произвольным X-Forwarded-For доверять нельзя.

В `/etc/al-furqan/site.env` значение `READER_CLIENTS='0.0.0.0/0 ::/0'` разрешает все адреса без фильтра по стране. Чтобы вернуться к закрытому тесту, замените значение списком разрешённых внешних IP через пробел и пересоздайте Caddy. Это не меняет правила SSH. Для прямого IPv6 нужен доступный IPv6-адрес и соответствующий адрес сервера в клиенте. Текущая сборка использует IPv4.

Лимиты одного процесса заданы в [limits.ts](../server/limits.ts). Счётчики пополняются постепенно. IP оператора или роутера может быть общим для нескольких пользователей.

| Область | Устойчивая частота в минуту | Запас после простоя |
|---|---:|---:|
| Один IPv4 или IPv6 /64 | 60 | 20 |
| Из них синхронизация | 12 | 6 |
| Сервер целиком | 200 | 30 |
| Из них синхронизация | 40 | 10 |

Одновременно обрабатывается до трёх запросов на сеть клиента, до шести на сервер и до трёх синхронизаций суммарно. При превышении сервер возвращает HTTP 429 и Retry-After в секундах. Счётчики хранятся в памяти, очищаются после простоя и сбрасываются при перезапуске. До 10 000 сетей. Для нескольких экземпляров нужен единый счётчик.

[Quran Foundation](https://api-docs.quran.foundation/docs/quickstart/rate-limits/) задаёт общий предел в 300 запросов за минуту с IP. Один запрос приложения может потребовать нескольких обращений к источнику. Поэтому [сервер](../server/content.ts) выдерживает интервал 220 мс между стартами исходящих запросов и при 429 приостанавливает их на Retry-After либо на 5 секунд. Не запускайте параллельно другие массовые загрузки с того же IP.

Ключ шлюза подтверждает связь Caddy с Node.js. Установку подлинного приложения он не проверяет. Для защиты от распределённого трафика нужны дополнительные меры у провайдера. Открывать универсальный прокси и распространять данные отдельно от приложения запрещено [условиями источника](https://api-docs.quran.foundation/legal/developer-terms/).

## Проверка с Mac без ключей

Запустите Docker Desktop. Из корня проекта выполните `./server/deploy/check.sh`. Скрипт поднимает временный Compose на loopback, использует тестовые значения, проверяет ограничения HTTPS и подмену IP без вызова Quran Foundation. Для реальной проверки каталога и начальной загрузки выполните `flutter test tool/reader_https_test.dart --dart-define=CHECK_BOOTSTRAP=true`.

## Первый запуск

На отдельном VPS нужны Docker Engine, Compose v2, Node.js 24 для конфигуратора и публичный IPv4 или домен с записью A. Разрешите TCP 80 и 443 для [автоматического HTTPS](https://caddyserver.com/docs/automatic-https). Для IP используется [короткоживущий сертификат](https://letsencrypt.org/2026/01/15/6day-and-ip-general-availability). Контролируйте продление. Сохраняйте том certificates при обновлении.

Передайте только исходники и конфигурацию сборки на проверенный SSH-хост. Пример предполагает настроенный алиас alfurqan.

```sh
cd server
ssh alfurqan 'umask 077 && mkdir /opt/alfurqan'
ssh alfurqan 'mkdir -p /opt/docs/release/site'
scp ../docs/release/site/{index,privacy}.html alfurqan:/opt/docs/release/site/
scp .dockerignore Dockerfile package.json package-lock.json tsconfig.json *.ts Caddyfile compose.https.yaml deploy/configure.mjs alfurqan:/opt/alfurqan/
```

Только на новом VPS создайте временный файл /run/alfurqan.env с правами 0600 и заполните QF_ENV, QF_SCOPES, QF_CLIENT_ID и QF_CLIENT_SECRET через защищённый редактор. Подставьте свой адрес. Вместо public можно указать один или несколько IPv4 для закрытого теста.

```sh
cd /opt/alfurqan
node --env-file=/run/alfurqan.env configure.mjs /etc/al-furqan reader.example.org public && rm /run/alfurqan.env
docker compose --env-file /etc/al-furqan/site.env -f compose.https.yaml up -d --build --wait
```

Конфигуратор создаёт каталог 0700 и файлы 0600. Ключ шлюза генерируется отдельно. Не публикуйте содержимое reader.env, gateway.caddy, вывод docker inspect или развёрнутую конфигурацию Compose. Доступ к Docker ограничьте администраторами.

## Обновление и откат

Перед обновлением сохраните прошлую версию кода, образ reader и site.env на VPS. Конфигуратор повторно не запускайте. Обновите файлы сборки и выполните из /opt/alfurqan на сервере

```sh
docker compose --env-file /etc/al-furqan/site.env -f compose.https.yaml up -d --build --force-recreate --wait
```

Если нужен только возврат к списку разрешённых IP, восстановите прежний site.env и выполните

```sh
docker compose --env-file /etc/al-furqan/site.env -f compose.https.yaml up -d --no-deps --force-recreate --wait https
```

При ошибке новой версии восстановите исходники предыдущей версии и повторите сборку с закрытым доступом. Проверьте каталог с разрешённой сети и ответ 403 с другой сети.
