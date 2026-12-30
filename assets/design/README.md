# Карты и экран чтения

| Файл относительно корня | Назначение |
|---|---|
| [assets/design/al_furqan_ui_map.png](al_furqan_ui_map.png) | Общая карта владельца, состояния чтения 5–10. Остальные состояния служат ориентиром. |
| [assets/design/al_furqan_reader_flow.png](al_furqan_reader_flow.png) | Основная карта владельца для чтения, управления, переворота, перевода, тафсира и выделения аята. |
| [lib/Feature/presentation/reader/quran_reader_page.dart](../../lib/Feature/presentation/reader/quran_reader_page.dart) | Корневой маршрут / для чтения. Долгое нажатие открывает [панель аята](../../lib/Feature/presentation/reader/verse_selection.dart) с двумя режимами аудио, доступными офлайн изданиями и [отправкой карточки](../../lib/Feature/presentation/reader/verse_share.dart). [Светлая и тёмная версии](../../lib/Feature/presentation/reader/verse_card.dart) строятся на устройстве. |
| [lib/Feature/presentation/reader/settings_page.dart](../../lib/Feature/presentation/reader/settings_page.dart) | Настройки из верхней панели, выбор языка и издания, аудио, очистка кэша и переход к описанию приложения. [Снимок iPhone 17 Pro Max](screens/reader_settings_ios.png) и [список языков на Pixel 10](screens/reader_settings_android.png). |
| [lib/Feature/presentation/reader/about_app_page.dart](../../lib/Feature/presentation/reader/about_app_page.dart) | Страница «О приложении» открывается из настроек. |

## Иконка и индикатор загрузки

На иконке — золотые наушники, раскрытая книга на деревянной подставке и светлая арка. Для индикатора загрузки используется вариант без наушников. Орнамент на страницах декоративный.

- [Исходник иконки](app_icon/launcher_source.png) и [мастер 1024 × 1024](app_icon/al_furqan.png) без прозрачности для iOS и обычных значков Android.
- [Фон](app_icon/background.png), [передний план](app_icon/book.png) и [одноцветная маска](app_icon/monochrome.png) для адаптивной иконки Android.
- [Исходник индикатора](app_icon/loader_source.png) и [ресурс Flutter](../images/reader_loader.png). Только этот уменьшенный PNG входит в набор ресурсов Flutter.
- [AlFrurqanLoader](../../lib/common/al_frurqan_loader.dart) рисует [движущийся лист и блики](../../lib/common/book_mark.dart) поверх книги. Если в системе включено уменьшение движения, книга остаётся неподвижной. [GIF для предпросмотра](app_icon/loader.gif) показывает один цикл.

После замены исходников запустите из корня проекта генерацию слоёв, предпросмотра и значков по [конфигурации](../../flutter_launcher_icons.yaml).

```sh
flutter test tool/render_icon.dart
dart run flutter_launcher_icons
```

## Проектные решения

В новой установке выбрана тёмно-синяя тема с голубым выделением по картам владельца. Сохранённая тема имеет приоритет. Для светлой темы сохранён тёплый цвет бумаги. Одиночное касание показывает панели на три секунды. Двойное касание переворачивает лист на 180° за 420 мс с одной сменой стороны. При уменьшении движения переход мгновенный. Свайп сохраняет выбранную сторону.

Джуз и хизб выводятся при наличии метаданных. Текст заголовков и маркеров берётся из Quran Foundation. Басмала допускается только при явной разметке и наличии текста. В карточке оборота указан источник выбранного издания, внизу есть отдельная кнопка возврата.

## Новые снимки

Отладочный сценарий Android использует только синтетические данные. Он показывает вёрстку и жесты. Реальную арабскую типографику, номера разделов и издания по этим снимкам проверять нельзя.

- [Android, чтение](screens/qfnew.png)
- [Android, временные панели](screens/qfpanel.png)
- [Android, оборот с тестовым содержимым](screens/qfback2.png)
- [iOS Simulator, сервер ещё не настроен](screens/qfios.png)

## Публичные ориентиры

[Just Pray](https://apps.apple.com/us/app/just-pray-track-muslim-prayer/id6747154163) изучен для иерархии важных действий и читаемости на тёмном фоне. [Quran.com для iPhone](https://quran-by-quran-com-kr-n.en.softonic.com/iphone) использован для сравнения навигации по страницам. Исходные изображения и элементы этих приложений в проект не переносились. Палитра, расположение панелей и концепция оборота взяты из задания и карт владельца.

## Снимки предыдущей версии

- [iPhone 17 Pro Max, страница 1](screens/ios_page_1.png)
- [Android, светлая тема и три суры на странице 604](screens/android_page_604.png)
- [Android, оборот страницы 604](screens/android_translation_604.png)
- [Android, перевод страницы 3 в авиарежиме](screens/android_offline_translation.png)
- [Android, воспроизведение локального файла в авиарежиме](screens/android_offline_audio.png)

Снимки использованы для проверки интерфейса. В приложении они не отображаются. Строки взяты из ответов UmmahAPI. Условия использования приведены в [контракте](../../docs/ummahapi_contract.md).

[Тафсир на обороте страницы 604](screens/android_tafsir_604.png) проверен с изданием Tafsir Muyassar на Android.

## Набор страниц мусхафа

В [ReaderPaper](../../lib/Feature/presentation/reader/paper.dart) верхнее поле рассчитывается по высоте полной страницы. На коротком развороте заголовок остаётся вверху, свободное место сохраняется под последним аятом. Заголовок, басмала и строки с аятами следуют друг за другом в порядке Content Sync. Для строк с признаком `center` используется горизонтальное центрирование.

Для оценки интервалов использован предоставленный владельцем образец страницы 128. В сравнении с [Scheherazade New](https://software.sil.org/scheherazade/) форма букв и положение огласовок в Uthmanic Hafs визуально ближе к образцу. Для KFGQPC Hafs сохранён [шрифт соответствующего издания](https://api-docs.quran.foundation/docs/tutorials/fonts/font-rendering/).

### Wood Style · Библиотека и чтецы

[Утверждённый макет](screens/wood_library_concept.png). Поиск изданий использует `edition_sheet.dart`, `library_shelf.dart` и `book_cover.dart`. Общая строка с аватаркой в `reciter_tile.dart` используется в `reciters_view.dart` и `voice_sheet.dart`. Все файлы находятся в `lib/Feature/presentation/reader/`.

Снимки Flutter из виджет-теста при ширине 390 логических пикселей с метаданными Quran Foundation. Тестовый шрифт и системные отступы могут отличаться от устройства.

| Каталог | Светлый дуб | Тёмный орех |
| --- | --- | --- |
| Тафсиры | [PNG](screens/wood_tafsir_light.png) | [PNG](screens/wood_tafsir_dark.png) |
| Переводы | [PNG](screens/wood_translation_light.png) | [PNG](screens/wood_translation_dark.png) |
| Чтецы | [PNG](screens/wood_voices_light.png) | [PNG](screens/wood_voices_dark.png) |
| Издание и переключатели | [PNG](screens/wood_card_light.png) | [PNG](screens/wood_card_dark.png) |
| Возврат к Мусхафу | [PNG](screens/wood_back_light.png) | [PNG](screens/wood_back_dark.png) |
| Аудиоплеер | [PNG](screens/wood_play_light.png) | [PNG](screens/wood_play_dark.png) |
| Суры чтеца | [PNG](screens/wood_audio_details_light.png) | [PNG](screens/wood_audio_details_dark.png) |
| Загрузка записей | [PNG](screens/wood_audio_download_light.png) | [PNG](screens/wood_audio_download_dark.png) |
| Удаление одной суры | [PNG](screens/wood_audio_remove_one_light.png) | [PNG](screens/wood_audio_remove_one_dark.png) |
| Удаление записей чтеца | [PNG](screens/wood_audio_remove_all_light.png) | [PNG](screens/wood_audio_remove_all_dark.png) |

На снимках чтецов и загрузок объём памяти, сохранённые записи и названия Demo взяты из тестового хранилища. Элементы каталога находятся в `reciters_view.dart`, подтверждение загрузки в `reciter_details.dart`, диалоги удаления в `audio_downloads.dart`.

### Настройки и навигация

Снимки Flutter при ширине 390 логических пикселей. Использованы тестовые настройки и данные кэша.

| Элемент | Светлый дуб | Тёмный орех |
| --- | --- | --- |
| Настройки | [PNG](screens/wood_settings_light.png) | [PNG](screens/wood_settings_dark.png) |
| Выбор языка | [PNG](screens/wood_languages_light.png) | [PNG](screens/wood_languages_dark.png) |
| Переход к странице | [PNG](screens/wood_jump_light.png) | [PNG](screens/wood_jump_dark.png) |
| Поиск сур и аятов | [PNG](screens/wood_tabs_light.png) | [PNG](screens/wood_tabs_dark.png) |
| О приложении | [PNG](screens/wood_about_light.png) | [PNG](screens/wood_about_dark.png) |

### История поиска аятов

[Светлая тема](screens/wood_verse_history_light.png) · [Тёмная тема](screens/wood_verse_history_dark.png). Снимки Flutter с тестовыми запросами. На вкладке аятов список под пустым полем открывает повторный поиск. За вывод отвечают `verse_results.dart` и `verse_history_list.dart`, за сохранение и удаление — `verse_history_bloc.dart` и `LocalVerseHistory` в `storage.dart`.
