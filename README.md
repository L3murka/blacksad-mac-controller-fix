# Blacksad: Under the Skin, Xbox controller fix for macOS

[Русский](#русский) | [English](#english)

## Русский

В Mac-версии Blacksad: Under the Skin из Steam геймпад Xbox, подключенный по Bluetooth, либо не работает вовсе, либо работает с ошибками. Игра его не видит, крестовина перестает отвечать после первого нажатия, кнопки путаются. С этим патчем работают стики, кнопки, курки и крестовина.

### Почему не работает

Игра читает геймпад через библиотеку InControl 2018 года. macOS показывает Bluetooth-геймпад Xbox дважды:
- сырое устройство с именем « Xbox Wireless Controller» (с пробелом в начале). InControl его не узнает, ось крестовины у него залипает после первого нажатия, курков не видно;
- системную копию «Microsoft GamePad-1» с раскладкой Xbox 360. Она работает без ошибок, но InControl не знает этого имени.

Патч меняет в `InControl.dll` три вещи:
1. Профиль Xbox 360 для Mac теперь узнает «Microsoft GamePad-1» и «Microsoft GamePad-2».
2. Сырые устройства со словами «Wireless Controller» в имени игра пропускает, остается только системная копия.
3. Короткое нажатие, которое началось и закончилось между двумя кадрами, засчитывается. Это помогает в QTE, где надо быстро жать кнопку.

### Что проверено

- macOS на Apple Silicon (M3 Pro), игра из Steam.
- Геймпад Xbox Wireless Controller по Bluetooth.

Xbox по проводу, старые версии macOS и Intel-маки я не проверял. DualSense (PS5) с патчем не работает: игра не видит его системную копию, а данные сырого DualSense она прочитать не может.

### Установка

1. Закройте игру.
2. Скачайте репозиторий (Code → Download ZIP) и распакуйте.
3. Откройте Терминал в папке репозитория и выполните:
   ```bash
   bash install.sh
   ```
   Если игра стоит не в стандартной библиотеке Steam, передайте путь к папке игры:
   ```bash
   bash install.sh "/путь/к/steamapps/common/Blacksad - Under the skin"
   ```
   Если `InControl.dll` той же версии, что проверял я, скрипт ставит полный патч. Если версия другая (например, после обновления игры), он меняет только имена устройств, пункты 1 и 2 выше. Если и этих строк в файле нет, он ничего не трогает. Оригинал сохраняется рядом как `InControl.dll.orig`.
4. В Steam выключите Steam Input:
   - Steam → Настройки → Контроллер: выключите поддержку контроллеров Xbox;
   - Свойства игры → Контроллер: «Отключить Steam Input».

   Без этого Steam перехватывает геймпад, появляются задержки и отключения.

Кнопка Xbox по-прежнему открывает оверлей Steam, в QTE ее лучше не трогать.

### Удаление

```bash
bash uninstall.sh
```

Можно также проверить целостность файлов игры в Steam, он вернет оригинальный файл. После обновления игры или такой проверки патч нужно поставить заново.

### Что внутри

- `patch/InControl.bsdiff` содержит разницу между оригинальным и исправленным `InControl.dll`. Сам файл игры в репозитории не лежит. Накладывается системной утилитой `bspatch`.
- `patch/patch_strings.pl` меняет имена устройств в файле любой версии. Новые строки короче старых, поэтому они пишутся на старое место, и размер файла не меняется.
- `patcher/` содержит исходник программы на C# и Mono.Cecil, которая делает исправленный файл из оригинала. Ее можно собрать и сверить результат:
  ```bash
  cd patcher
  dotnet run -- "<папка Managed>/InControl.dll.orig" InControl.patched.dll
  shasum -a 256 InControl.patched.dll
  ```
  Сумма должна быть `3776781ca7655673a73776085eb77ade7193b1988ea8d7efb633126d3cc33976`.

## English

In the Steam Mac version of Blacksad: Under the Skin, an Xbox controller connected over Bluetooth either does not work at all or works badly. The game does not detect it, the D-pad stops responding after the first press, and buttons get mixed up. With this patch the sticks, buttons, triggers and D-pad all work.

### Why it breaks

The game reads controllers through InControl, a 2018 input library. macOS exposes a Bluetooth Xbox controller twice:
- the raw device named " Xbox Wireless Controller" (with a leading space). InControl does not recognize it, its D-pad axis sticks after the first press, and the triggers are missing;
- a system copy named "Microsoft GamePad-1" with the Xbox 360 layout. It works cleanly, but InControl does not know this name.

The patch changes three things in `InControl.dll`:
1. The Xbox 360 Mac profile now matches "Microsoft GamePad-1" and "Microsoft GamePad-2".
2. Raw devices with "Wireless Controller" in the name are skipped, so only the system copy is used.
3. A press that starts and ends between two frames is still counted. This helps with button-mashing QTEs.

### Tested on

- macOS on Apple Silicon (M3 Pro), Steam version of the game.
- Xbox Wireless Controller over Bluetooth.

Wired Xbox controllers, older macOS versions and Intel Macs were not tested. DualSense (PS5) does not work with this patch: the game does not see its system copy and cannot read the raw DualSense data.

### Install

1. Quit the game.
2. Download the repository (Code → Download ZIP) and unpack it.
3. Open Terminal in the repository folder and run:
   ```bash
   bash install.sh
   ```
   If the game is not in the default Steam library, pass the game folder:
   ```bash
   bash install.sh "/path/to/steamapps/common/Blacksad - Under the skin"
   ```
   If `InControl.dll` is the version I tested, the script applies the full patch. If the version differs (for example after a game update), it changes only the device names, items 1 and 2 above. If those strings are missing too, it changes nothing. The original is kept next to it as `InControl.dll.orig`.
4. Turn off Steam Input in Steam:
   - Steam → Settings → Controller: turn off Xbox controller support;
   - game Properties → Controller: "Disable Steam Input".

   Otherwise Steam grabs the controller, which causes lag and disconnects.

The Xbox button still opens the Steam overlay, so avoid it during QTEs.

### Uninstall

```bash
bash uninstall.sh
```

Verifying the game files in Steam also restores the original. After a game update or such a check, install the patch again.

### What is inside

- `patch/InControl.bsdiff` is the difference between the original and the patched `InControl.dll`. The game file itself is not in the repository. It is applied with the built-in `bspatch` tool.
- `patch/patch_strings.pl` changes the device names in any version of the file. The new strings are shorter than the old ones, so they are written in place and the file size stays the same.
- `patcher/` holds the C# source (Mono.Cecil) of the program that builds the patched file from the original. You can build it and compare the result:
  ```bash
  cd patcher
  dotnet run -- "<Managed folder>/InControl.dll.orig" InControl.patched.dll
  shasum -a 256 InControl.patched.dll
  ```
  The checksum should be `3776781ca7655673a73776085eb77ade7193b1988ea8d7efb633126d3cc33976`.

## License

Scripts and patcher source are under the MIT license, see `LICENSE`. The game and the InControl library belong to their owners.
