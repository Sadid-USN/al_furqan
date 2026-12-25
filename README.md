# Al-Furqan

Flutter-приложение для чтения. Текущий этап ограничен QuranReaderPage. Карты и снимки приведены в [описании дизайна](assets/design/README.md).

Клиент получает данные через закрытый HTTPS-сервис из [server](server/). Для запуска без доступа к Quran Foundation есть отдельный отладочный сценарий с нейтральными строками и SQLite в памяти.

```sh
flutter pub get
flutter analyze
flutter test
flutter run -t test/reader_preview.dart
```

Обычная сборка без адреса сервера показывает состояние «Сервер Quran Foundation ещё не настроен». После подготовки сервера укажите его адрес с завершающим слешем. Пример использует зарезервированное доменное имя.

```sh
flutter run --dart-define=READER_URL=https://reader.example.org/reader/prelive/
```

[Сервер, API и ограничения](docs/quran_foundation_contract.md) · [Проверки](docs/reader_review.md) · [Лицензия Amiri Quran](assets/fonts/OFL.txt)
