# Сверка Al-Furqan с JavaScript SDK Quran Foundation

Проверены [обзор SDK](https://api-docs.quran.foundation/docs/sdk/javascript/) и 23 подраздела JS/TS. Для сравнения использован официальный пакет `@quranjs/api` версии 4.6.1 во временном каталоге. В [зависимостях сервера](../server/package.json) его нет. Flutter и сервер продолжают использовать существующий HTTP-контракт.

## Главный вывод

Схема Flutter → собственный сервер → Content API подходит для чтения. Переход на SDK имеет смысл для сопровождения TypeScript-кода. Оснований ожидать, что установка пакета устранит `401 invalid_client`, не найдено.

Во время сверки SDK использовали синтетические ключи. Позже поддержка подтвердила, что для Production использовался секрет Prelive. После обновления пары Production сервер получил токен и список из 114 сур без изменений в OAuth2.

## Что проверено экспериментально

В Node.js перехватили вызовы `fetch` до отправки в сеть. Передали синтетическую пару в `createServerClient` с `contentScopeMode: "granular"` и в [foundation()](../server/content.ts#L32). Когда обе стороны запрашивали только `content.quran.read` для списка сур, совпали адрес, метод, Basic-авторизация, Accept, Content-Type и тело запроса. Это сравнение одного запроса. Обычная конфигурация сервера запрашивает сразу шесть разрешений.

Второй тест подставлял нейтральные ответы для шести операций. SDK запрашивал следующие права и повторно использовал токен Корана для страницы.

| Вызов SDK | Разрешение | Реализация проекта |
|---|---|---|
| `chapters.list` | `content.quran.read` | Метаданные сур запрашиваются с языком ru |
| `verses.byPageResponse` | `content.quran.read` | Постраничный запрос, обработка пагинации и дополнительная проверка через Pages Lookup |
| `resources.translations.list` | `content.translations.read` | Каталог переводов |
| `resources.tafsirs.list` | `content.tafsirs.read` | Каталог тафсиров |
| `resources.recitations.list` | `content.audio.read` | Каталог поаятных записей |
| `resources.sync` | `content.sync.read` | Первичная загрузка и изменения выбранного ресурса |

Для этих шести операций SDK не запрашивал `content.metadata.read`. Проверить необходимость этого права для остальных маршрутов можно отдельно. [Server Quickstart](https://api-docs.quran.foundation/docs/sdk/javascript/server-quickstart/) описывает автоматическое переключение режима при `invalid_scope`. Это другой ответ OAuth. [Ручная авторизация](https://api-docs.quran.foundation/docs/quickstart/manual-authentication/) допускает несколько выданных прав в одном запросе.

## Что стоит проверить в первую очередь

### 1. Целостность страниц и разметка

- [Маршрут страницы](../server/content.ts#L235) проверяет пагинацию, крайние ключи и номер страницы, но передаёт пустой массив `lines`. До синхронизации у страницы нет информации о расположении заголовков.
- [Сборка страницы из SQLite](../lib/Feature/data/reader/sync.dart#L268) отбрасывает строки `center`. [Виджет](../lib/Feature/presentation/reader/paper.dart#L194) центрирует короткие строки по собственному правилу. В типе `MushafLineSnapshotRecord` SDK 4.6.1 есть явное центрирование. Строка `bismillah` обозначает место басмалы, а поле текста в этом типе не гарантировано. Сейчас без текста строка пропускается.
- [Индекс разделов](../lib/Feature/data/reader/sync.dart#L310) требует заполненные границы и `verse_mapping`. Тип `QuranCoreBoundaryFields` допускает null. При нехватке метаданных возможен отказ всей страницы. Стоит проверить сценарий, где корректный текст доступен, а недостоверный номер раздела скрыт.
- Для приёмки сравнить один и тот же лист до и после Content Sync. Проверить начало и конец издания, короткие строки, несколько сур и переход аята между страницами.

### 2. Аудио и подсветка

[Репозиторий](../lib/Feature/data/reader/foundation_repository.dart#L146) использует группу `recitations` и поаятные файлы. [Проверка интервалов](../lib/Feature/data/reader/contract.dart#L247) принимает только полное покрытие отдельными словами. Если интервал охватывает несколько слов, сохраняется подсветка аята. Это сознательное ограничение точности.

[Проверка Production](../server/verify.ts#L100) запрашивает запись суры и [проверяет тройки таймкодов](../server/timing.ts). В рабочем маршруте синхронизации нет `chapter_recitations`. Даже успешная проверка записи суры не докажет, что Flutter воспроизводит её с пословной подсветкой. Идентификаторы поаятной записи, чтеца суры и ресурса синхронизации требуют отдельной привязки.

### 3. Синхронизация и ошибки

[Сервер](../server/content.ts#L133) проходит страницы изменений и запрашивает снимки. [SQLite](../lib/Feature/data/reader/sync.dart#L184) применяет изменения и сохраняет отметку в транзакции. Проверка одновременных запросов и отката есть в [тестах](../test/content_sync_test.dart).

- При любом 400 или 422 в процессе обновления сервер повторяет первоначальную загрузку. Это может привести к повторному скачиванию большого набора даже при ошибке самого снимка. Стоит ограничить восстановление подтверждённой ошибкой токена синхронизации.
- Сервер собирает изменения в памяти. Для больших снимков нужно измерить потребление памяти на сервере и телефоне. SDK поддерживает условную загрузку по ETag. В проекте она пока отсутствует.
- [Сервер приложения](../server/main.ts) передаёт HTTP-статус без описания. [Flutter](../lib/core/reader/foundation.dart#L76) объединяет 401 и 403. Для диагностики полезно различать ошибку авторизации сервера и отказ конкретному ресурсу без передачи секретов на устройство.

## Если переходить на SDK

1. Сохранить интерфейс Flutter и закрытые маршруты сервера. Подключать `@quranjs/api/server` только на сервере. Для нового клиента явно выбрать granular. При работе с Prelive задать оба адреса среды.
2. Начать с одного маршрута списка сур. SDK распаковывает ответ в массив и меняет имена полей. На тестовых данных `name_arabic` стало `nameArabic`, а `reciter_name` стало `reciterName`. [Декодеры Flutter](../lib/Feature/data/reader/contract.dart#L121) ожидают исходные имена. Перед заменой нужен преобразователь и тест совместимости.
3. Явно задавать язык метаданных. Для методов SDK по умолчанию используется ar, для REST без параметра — en. Выбор перевода остаётся независимым.
4. Использовать `byPageResponse`, чтобы сохранить сведения о пагинации. Отдельно проверить ключи аятов, поля снимков и различие идентификаторов аудио. Сохранять только один механизм управления токенами на каждый маршрут.

## Карта прочитанных разделов

| Документация | Применимость к проекту |
|---|---|
| [App Shapes](https://api-docs.quran.foundation/docs/sdk/javascript/app-shapes/) · [Runtime Matrix](https://api-docs.quran.foundation/docs/sdk/javascript/runtime-matrix/) · [Auth Matrix](https://api-docs.quran.foundation/docs/sdk/javascript/auth-matrix/) · [SDK Entrypoint Matrix](https://api-docs.quran.foundation/docs/sdk/javascript/entrypoint-matrix/) · [APIs By Runtime](https://api-docs.quran.foundation/docs/sdk/javascript/apis-by-runtime/) | Выбор среды и серверное хранение секретов |
| [Server Quickstart](https://api-docs.quran.foundation/docs/sdk/javascript/server-quickstart/) · [Public Quickstart](https://api-docs.quran.foundation/docs/sdk/javascript/public-quickstart/) · [Full-Stack Quickstart](https://api-docs.quran.foundation/docs/sdk/javascript/full-stack/) | Серверный доступ к содержимому. Вход пользователя через PKCE для чтения не требуется |
| [App State](https://api-docs.quran.foundation/docs/sdk/javascript/app-state/) · [User Sync](https://api-docs.quran.foundation/docs/sdk/javascript/sync/) | Синхронизация пользовательского аккаунта. Сейчас закладки и прогресс локальные |
| [Chapters API](https://api-docs.quran.foundation/docs/sdk/javascript/chapters/) · [Verses API](https://api-docs.quran.foundation/docs/sdk/javascript/verses/) · [Juzs API](https://api-docs.quran.foundation/docs/sdk/javascript/juzs/) | Суры, страницы, пагинация и разделы |
| [Audio API](https://api-docs.quran.foundation/docs/sdk/javascript/audio/) · [Resources API](https://api-docs.quran.foundation/docs/sdk/javascript/resources/) | Чтецы, издания, таймкоды, наборы для офлайн-чтения |
| [Hadith References API](https://api-docs.quran.foundation/docs/sdk/javascript/hadith-references/) · [Related Verses API](https://api-docs.quran.foundation/docs/sdk/javascript/related-verses/) · [Answers API](https://api-docs.quran.foundation/docs/sdk/javascript/answers/) · [QuranReflect Posts](https://api-docs.quran.foundation/docs/sdk/javascript/quranreflect-posts/) | Дополнительные функции вне текущего экрана |
| [Search API](https://api-docs.quran.foundation/docs/sdk/javascript/search/) | Для серверного поиска требуется отдельный доступ. В приложении есть локальная фильтрация сур |
| [Common Errors](https://api-docs.quran.foundation/docs/sdk/javascript/common-errors/) · [Migration Cheat Sheet](https://api-docs.quran.foundation/docs/sdk/javascript/migration-cheat-sheet/) · [Legacy Migration Guide](https://api-docs.quran.foundation/docs/sdk/javascript/v1-migration-guide/) | Диагностика и выбор точки входа. Миграция со старого QuranClient к проекту не относится |
