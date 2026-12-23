# Tetris iOS

Простой мобильный Тетрис для iPhone на **SwiftUI**.

## Что есть
- Поле 10×20, счёт / линии / уровень
- Следующая фигура
- Кнопки: влево, вправо, поворот, вниз, сброс
- Свайпы / тап для управления
- Пауза и рестарт, экран окончания игры

## Сборка неподписанного IPA

На Windows собрать iOS IPA нельзя, поэтому сборка идёт в облаке на macOS.

### Вариант 1: Codemagic (работает без GitHub Actions)
GitHub Actions hosted macOS-runner'ы сейчас не выделяют job'ы для этого аккаунта,
поэтому основной рабочий путь — **Codemagic** (бесплатный тариф, macOS M2):

1. Откройте https://codemagic.io и войдите через GitHub (аккаунт `DraconZmea-maker`).
2. **Add application** → выберите репозиторий `tetris-ios`.
3. Codemagic сам подхватит `codemagic.yaml` (workflow **ios-unsigned**).
4. Нажмите **Start new build** → дождитесь окончания.
5. Скачайте артефакт **`TetrisIOS-unsigned.ipa`**.
6. Подпишите IPA сами на iPhone.

### Вариант 2: GitHub Actions
В репозитории есть workflow'ы `.github/workflows/build-ipa.yml` и
`build-ipa-macos26-intel.yml`. Но если GitHub не выделяет runner
(`The job was not acquired by Runner of type hosted`), используйте Codemagic.
