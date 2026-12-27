# Al-Furqan · App Store · 1.0.0 (25)

## 1. Карточка приложения

Откройте [App Store Connect](https://appstoreconnect.apple.com/) → Apps. Если карточки ещё нет, выберите «+» → New App. Проверьте команду разработчика и доступность имени.

| Поле | Значение |
| --- | --- |
| Platform | iOS |
| Name | Al-Furqan |
| Bundle ID | app.alfurqan.reader |
| SKU для новой карточки | ALFURQAN-IOS-001 |
| Primary language | English (U.S.) |
| Дополнительная локализация | Russian |
| Предлагаемые категории | Books, Reference |
| Цена | Free |
| Support URL | https://162.243.53.45/support |
| Privacy Policy URL | https://162.243.53.45/privacy |

Перенесите поля из en-US.txt и ru.txt в соответствующие локализации. Для первой версии пропустите What's New. В store-images выберите папку по названию устройства и требуемому размеру. Для iPhone Duo подготовлены рекламные композиции на основе снимков iPhone Pro Max. Проверьте их в Preview. В папках Header и Search Results лежат отдельные баннеры. См. [размеры снимков Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/).

## 2. Сборка

1. Сохраните IPA и одноимённый архив .xcarchive из build/store-releases/ios-25 вне build до следующего flutter clean. Архив содержит символы для разбора сбоев.
2. Войдите в Transporter на Mac, добавьте Al-Furqan-1.0.0-25.ipa и выберите Deliver. Если сборка 25 уже загружена для этой версии, проверьте её в App Store Connect перед повторной отправкой.
3. После обработки проверьте сообщения Apple и установите сборку через TestFlight. Проверьте первый запуск по мобильной сети, выбор системного языка, ручное переключение, загрузку перевода и аудио, повторный запуск без сети, поворот экрана и работу ссылок. Повторите на iPad.
4. Выберите сборку 25 в версии 1.0.0. В App Review Information внесите действующие имя, телефон и почту для связи с Apple. Предложенный контакт — Sadid Idibekov, ulamuyaman@gmail.com. Вставьте review-notes.txt в Notes. Вход не требуется.

## 3. До отправки на проверку

- Подтвердите права на приложение и использование материалов третьих лиц по [условиям Quran Foundation](https://api-docs.quran.foundation/legal/developer-terms/). Для поля Copyright при подтверждении правообладателя приложения укажите 2026 Sadid Idibekov.
- Заполните возрастную анкету, выберите территории и подтвердите статус продавца для ЕС по фактическим обстоятельствам.
- Сверьте [App Privacy](https://developer.apple.com/app-store/app-privacy-details/) с политикой, отчётом Xcode, обработкой IP для ограничения запросов, сроками хранения журналов VPS и обработкой запросов к аудио на CDN. До проверки этих данных не выбирайте автоматически Data Not Collected.
- Проверьте [экспортную анкету](https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance/) по фактическому использованию шифрования в приложении и библиотеках.
- Проверьте доступность обеих ссылок с внешней сети. Выберите ручной выпуск после одобрения. После проверки всех полей нажмите Add for Review, затем Submit for Review.
