# TWRP device tree for BALMUDA Phone (A101BM / X01A)

**English** | [Русский](#русский)

TWRP 3.7.1 (twrp-12.1) for BALMUDA Phone, Qualcomm SM7250 (`lito`).
One image works on both models, A101BM and X01A.

Prebuilt images are on the [Releases](../../releases) page.

## Features

- Decryption of `/data` (FBE v2 + metadata encryption): stock ROM and LineageOS,
  with or without a PIN or pattern.
- MTP, ADB, sideload, fastbootd, USB OTG (FAT32; exFAT and NTFS via FUSE).
- Boot, DTBO and VBMeta use image backups. Persist uses a file backup.
  This source tree adds EFS as a local backup-only group (modemst1, modemst2, fsg, fsc).
  The 20261031 image does not offer that group. Keep these files private and tied to the original phone.
- Correct battery level, screen off on timeout.
- After Format Data, you can install ZIPs from USB-OTG or ADB sideload without
  restarting recovery. Android recreates internal shared storage on first boot.
  Formatting data alone leaves system add-ons such as GApps installed.
- **Advanced → Clean install** erases all user data, including files in internal
  storage, and formats `system`, `system_ext` and `product` on the active slot.
  Back up your files and have a full ROM ready on USB-OTG or via ADB sideload.
  Swipe only when ready to erase. Install the ROM before rebooting to Android.
  The other slot shares the same user data. For ordinary updates skip this step.
- **MindTheGapps 17.** Reboot → System leaves Play services alone. For the
  20261129 ROM or another Android kernel without EROFS, install the ROM and
  MindTheGapps, then open **Advanced → GApps fix** and swipe
  before booting Android. This extracts Play services from the supported
  prodvic APEX on the booted slot. Reboot recovery first if you changed slots.
  Unmount Product in Mount if necessary. The fix requires an unlocked phone
  and enough free space to verify the APK and both XML files before removing
  the APEX. Stop on errors and check the recovery log.
  Skip this step on v7 and other builds with working native GMS APEX.
  Working installations with extracted Play services need no changes.
  Do not reinstall GApps after a normal update. The October TWRP still
  converts APEX on Reboot → System. Use adb reboot there for native GMS.

## Notes

- **Boot image header.** Keymaster binds the encryption keys to the OS version and
  patch level in the boot image header. This TWRP uses the stock values
  (`11.0.0` / `2023-09`). A ROM whose boot image has other values cannot be decrypted;
  TWRP says so, and Wipe → Format Data is the way out. LineageOS for BALMUDA Phone
  uses the stock values in its boot image header.
- **A/B.** The phone has separate `recovery_a` / `recovery_b` partitions.
  Flash TWRP to the recovery partition of the active slot.
  After changing slots, reboot into recovery and verify the booted slot before installing ZIPs.
- The bootloader must be unlocked. One-button tool: [balmunlock](https://github.com/glebn2/balmunlock).

## Install

```
fastboot boot TWRP-3.7.1_12-BALMUDA_Phone-<date>.img
```

To keep it, flash it from TWRP (Install → Install Image → Recovery), or:

```
fastboot flash recovery_b TWRP-3.7.1_12-BALMUDA_Phone-<date>.img   # or recovery_a if slot a is active
```

## Build

```
repo init --depth=1 -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp.git -b twrp-12.1
repo sync
git clone -b twrp-12.1 https://github.com/glebn2/twrp_device_balmuda_A101BM device/balmuda/A101BM
device/balmuda/A101BM/patches/apply.sh
. build/envsetup.sh
lunch twrp_A101BM-eng
mka recoveryimage
```

The image is `out/target/product/A101BM/recovery.img`.

`patches/` holds fixes for `bootable/recovery`, `system/vold` and `external/lptools` (see the commit
messages in each patch).

## Prebuilts

- `prebuilt/kernel`, `prebuilt/dtb/stock.dtb`, `prebuilt/dtbo.img`: stock kernel,
  DTB and DTBO from the recovery image of firmware 1.280 (not rebuilt from source).
- `recovery/root`: stock vendor binaries needed for decryption, battery and
  boot control, listed with their origin and SHA-256 in `proprietary-files-recovery.csv`.
- `recovery/root/system/bin/fsck.erofs`: built from `external/erofs-utils`
  (`fsck.erofs.recovery`) of LineageOS 24, used by the GMS fix.

## License

The device tree is licensed under Apache-2.0. TWRP and the patches in `patches/`
follow the licenses of the projects they apply to. Proprietary files belong to
their respective owners.

---

## Русский

TWRP 3.7.1 (twrp-12.1) для BALMUDA Phone, Qualcomm SM7250 (`lito`).
Один образ подходит для обеих моделей, A101BM и X01A.

Готовые образы — на странице [Releases](../../releases).

### Возможности

- Расшифровка `/data` (FBE v2 + шифрование метаданных): стоковая прошивка и LineageOS,
  с PIN-кодом или графическим ключом и без них.
- MTP, ADB, sideload, fastbootd, USB OTG (FAT32; exFAT и NTFS через FUSE).
- Boot, DTBO и VBMeta сохраняются образами, Persist — файлами.
  В исходниках добавлена локальная резервная копия EFS (modemst1, modemst2, fsg, fsc) без восстановления.
  В образе 20261031 эта группа недоступна. Храните копию отдельно для каждого телефона и не публикуйте её.
- Правильный уровень заряда, экран гаснет по таймауту.
- Сразу после Format Data можно устанавливать ZIP через USB-OTG или ADB sideload
  без перезагрузки recovery. Общую внутреннюю память Android создаст при первом
  запуске. Само форматирование данных не удаляет системные дополнения, включая GApps.
- **Дополнительно → Чистая установка** стирает все данные, включая файлы
  во внутренней памяти, и форматирует `system`, `system_ext` и `product`
  активного слота. Заранее сделайте резервную копию и подготовьте полную
  прошивку на USB-OTG или на ПК для ADB sideload. Свайп запускает стирание.
  Установите прошивку до загрузки Android. У обоих слотов общие данные.
  Для обычного обновления этот пункт не нужен.
- **MindTheGapps 17.** При выходе в систему эта сборка TWRP оставляет GApps
  как есть. Для прошивки от 29 ноября 2026 года и других ядер без EROFS
  установите прошивку и MindTheGapps. До загрузки Android откройте
  **Дополнительно → Патч GApps** (Advanced → GApps fix)
  и подтвердите действие свайпом. Сервисы Google будут извлечены из APEX
  prodvic на слоте, с которого запущено recovery. После смены слота сначала
  перезапустите recovery. Если Product подключён, отключите его в Mount.
  Нужны разблокированный загрузчик и свободное место для проверки APK и двух
  XML до удаления APEX. При ошибке проверьте журнал recovery.
  На v7 и других сборках с работающим нативным GMS APEX пропустите этот шаг.
  Уже распакованные GApps продолжат работать. После обычного обновления
  переустанавливать их не нужно. Октябрьский TWRP по-прежнему конвертирует
  APEX при выходе в систему. С нативным GMS в нём используйте adb reboot.

### Примечания

- **Заголовок boot-образа.** Keymaster привязывает ключи шифрования к версии ОС и уровню
  патчей из заголовка boot-образа. Этот TWRP использует стоковые значения (`11.0.0` / `2023-09`).
  Прошивку, у которой в boot-образе другие значения, расшифровать нельзя; TWRP об этом сообщает,
  выход — Wipe → Format Data. LineageOS для BALMUDA Phone использует стоковые значения.
- **A/B.** В телефоне отдельные разделы `recovery_a` / `recovery_b`.
  После смены слота перезагрузитесь в recovery и проверьте слот перед установкой ZIP.
  Прошивайте TWRP в recovery активного слота.
- Загрузчик должен быть разблокирован. Утилита разблокировки в одну кнопку:
  [balmunlock](https://github.com/glebn2/balmunlock).

### Установка

```
fastboot boot TWRP-3.7.1_12-BALMUDA_Phone-<дата>.img
```

Чтобы оставить его насовсем, прошейте его из TWRP (Install → Install Image → Recovery) или так:

```
fastboot flash recovery_b TWRP-3.7.1_12-BALMUDA_Phone-<дата>.img   # или recovery_a, если активен слот a
```

### Сборка

Команды — в разделе [Build](#build). Образ: `out/target/product/A101BM/recovery.img`.

В `patches/` — исправления для `bootable/recovery`, `system/vold` и `external/lptools`
(подробности — в описании коммита каждого патча).

### Готовые файлы

- `prebuilt/kernel`, `prebuilt/dtb/stock.dtb`, `prebuilt/dtbo.img`: штатные ядро,
  DTB и DTBO из recovery-образа прошивки 1.280 (не пересобраны из исходников).
- `recovery/root`: штатные бинарники vendor для расшифровки, батареи и управления загрузкой,
  с происхождением и SHA-256 в `proprietary-files-recovery.csv`.
- `recovery/root/system/bin/fsck.erofs`: собран из `external/erofs-utils`
  (`fsck.erofs.recovery`) LineageOS 24, используется GMS fix.

### Лицензия

Дерево устройства распространяется по лицензии Apache-2.0. TWRP и патчи в `patches/`
следуют лицензиям проектов, к которым они применяются. Проприетарные файлы принадлежат
их правообладателям.
