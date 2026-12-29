# Moving to Godot 4.8

Released with launcher 0.39.0. What changed, and how to go back.

## What changes for players

- `.deck` games are source and media, not engine files: the same package runs on 4.7.2 and 4.8.
- Installed programs (4.7) ignore a 4.8 launcher pack and keep opening. They then offer the whole program: Linux replaces
  itself, Windows and macOS download it once by hand. After that, packs update by themselves again.
- Saves read the same in both directions. Fights between a 4.7 and a 4.8 player stay in step.
- Linux needs glibc 2.34 (Ubuntu 22.04 or later). 4.7.2 needed 2.28.
- Android keeps its 4.7 program, and gets no more launcher packs, until a 4.8 APK is signed with the original key.
  The workflow builds one only when `ANDROID_KEYSTORE_BASE64` and `ANDROID_KEYSTORE_PASSWORD` are set.

## Going back

0.38.1 is the last version on 4.7.2; its files stay on its GitHub release. A 4.8 program ignores 4.7 packs, so going back is a
new, higher version built with 4.7.2 again: programs still on 4.7 take it by themselves, 4.8 ones download it once by hand.
