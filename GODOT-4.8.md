# Moving to Godot 4.8

What changes, and what to do on the day it is released. Nothing here reaches players until this branch is merged into `main`.

## What changes for players

- `.deck` games are source and media, not engine files: the same package runs on 4.7.2 and 4.8.
- Installed programs (4.7) ignore a 4.8 launcher pack and keep opening. They then offer the whole program: Linux replaces
  itself, Windows and macOS download it once by hand. After that, packs update by themselves again.
- Saves read the same in both directions. Fights between a 4.7 and a 4.8 player stay in step.
- Linux needs glibc 2.34 (Ubuntu 22.04 or later). 4.7.2 needed 2.28.
- Android keeps its 4.7 program, and gets no more launcher packs, until a 4.8 APK is signed with the original key.
  The workflow builds one only when `ANDROID_KEYSTORE_BASE64` and `ANDROID_KEYSTORE_PASSWORD` are set.

## On the day

1. Raise `config/version`, `version/code`, `version/name` and `WHATS-NEW.txt`, and say that Windows and Mac need one download.
2. Merge into `main` once the owner has authorised that release.
3. Watch the run, then see that a 4.7 program offers the download and a 4.8 one takes the next pack.
