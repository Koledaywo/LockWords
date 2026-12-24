# LockWords

Английское слово, фразовый глагол, идиома или разговорная фраза на экране блокировки iPhone. Каждый час новая, с транскрипцией и переводом на русский.

- **1854 фразы от B1 до C2**: слова, фразовые глаголы, идиомы, устойчивые сочетания, разговорные фразы, пословицы, «ложные друзья переводчика», немного сленга
- у каждой транскрипция (американское произношение, для всего, кроме разговорных фраз), перевод и два примера употребления; на экране блокировки показывается первый, на домашнем экране и в приложении оба
- фраза меняется ровно в начале каждого часа, полный круг без повторов занимает около 77 дней
- виджеты: под часами (прямоугольный), над часами (одна строка), на домашнем экране (с примером)
- кнопки ◀ ▶ на виджете листают фразы назад и вперёд, дальше смена идёт каждый час от выбранной (в варианте со Scriptable кнопок нет)
- в приложении видно текущую фразу и следующие 12

Можно поставить двумя способами: нативным приложением через Xcode или скриптом для [Scriptable](https://apps.apple.com/app/scriptable/id1405459188) без Mac.

## Вариант 1: Scriptable (без Mac)

1. Установи Scriptable из App Store.
2. Скачай [`scriptable/LockWords.js`](scriptable/LockWords.js) и сохрани в Files → On My iPhone → Scriptable (или создай новый скрипт и вставь содержимое).
3. Экран блокировки → Customize → Lock Screen → добавь виджет Scriptable → тапни по нему → Script: LockWords.

Когда обновлять виджет, решает iOS, поэтому фраза меняется «примерно раз в час».

## Вариант 2: нативное приложение (Mac + Xcode)

Нужны Xcode 26+ (под свою версию macOS/iOS), [XcodeGen](https://github.com/yonaskolb/XcodeGen) и бесплатный Apple ID.

```sh
brew install xcodegen
# в project.yml поменяй bundleIdPrefix и PRODUCT_BUNDLE_IDENTIFIER на свои (com.<ты>.lockwords)
DEVELOPMENT_TEAM=<твой Team ID> xcodegen generate
```

Team ID найдёшь в Xcode → Settings → Apple Accounts → твой аккаунт → Personal Team.

Подключи iPhone кабелем, разблокируй и выполни:

```sh
UDID=$(xcrun devicectl list devices | awk '/iPhone/ && /physical/ {for(i=1;i<=NF;i++) if($i~/^[0-9A-F]{8}-[0-9A-F]{16}$/){print $i; exit}}')
xcodebuild -project LockWords.xcodeproj -scheme LockWords -configuration Release \
  -destination "platform=iOS,id=$UDID" -allowProvisioningUpdates -allowProvisioningDeviceRegistration \
  -derivedDataPath build build
xcrun devicectl device install app --device "$UDID" build/Build/Products/Release-iphoneos/LockWords.app
```

На iPhone: Settings → General → VPN & Device Management → Developer App → Trust. Открой LockWords один раз, потом добавь виджет на экран блокировки.

### Подпись на 7 дней

С бесплатным Apple ID приложение работает 7 дней. [`reinstall.sh`](reinstall.sh) пересобирает его со свежей подписью и переставляет, если с прошлой установки прошло больше 4 дней. Его можно запускать раз в час через launchd:

```sh
# поменяй путь в plist на свой, если проект лежит не в ~/LockWords
cp launchd/com.lockwords.reinstall.plist ~/Library/LaunchAgents/
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.lockwords.reinstall.plist
```

Телефон должен быть разблокирован и подключён к Mac кабелем или находиться с ним в одной Wi‑Fi сети. Принудительно: `zsh reinstall.sh --force`.

## Свои фразы

Фразы лежат в `data/*.txt`, одна на строку:

```
уровень|тип|english|русский|пример 1|пример 2
B2|pv|to rule out|исключить|We can't rule it out.|Doctors ruled out anything serious.
```

Типы: `w` — слово, `pv` — фразовый глагол, `id` — идиома, `col` — сочетание, `s` — фраза. После правки выполни `python3 build_scriptable.py scriptable/LockWords.js`. Скрипт уберёт дубли, перемешает фразы, соберёт транскрипции и обновит `Shared/phrases.txt` (для приложения) и `scriptable/LockWords.js`.

### Транскрипция

Транскрипция фразы собирается из словаря слов `data/ipa.txt` (`слово|транскрипция`). Служебные слова внутри фраз берутся в слабой форме (`tə`, `əv`, `ðə`), «to» перед глаголом отбрасывается. Если фразе нужна особая транскрипция (например, *wind* /wɪnd/ в идиоме, а не /waɪnd/), впиши её целиком в `data/ipa_phrases.txt` (`english|/транскрипция/`).

Новые слова добавляются в словарь из [CMU Pronouncing Dictionary](https://github.com/cmusphinx/cmudict):

```sh
curl -LO https://raw.githubusercontent.com/cmusphinx/cmudict/master/cmudict.dict
python3 tools/make_ipa.py cmudict.dict
```

Скрипт не трогает уже записанные слова и печатает те, которых нет в CMU (`MISSING`) и у которых несколько вариантов ударения (`CHECK`). Их стоит проверить и при необходимости поправить в `data/ipa.txt` руками.

## Say thanks

Если LockWords тебе пригодился, можно сказать спасибо в USDT (TRC20):

```
TRsEnPNvMP9dvuNVsS7U9Z3ZhrwnT3WLEy
```

## License

MIT
