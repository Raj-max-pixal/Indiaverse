# Tamil voices
The lines in `ta.tsv` were spoken by the Tamil voices (man and woman) of **Indic-TTS by AI4Bharat** (MIT licence, https://github.com/AI4Bharat/Indic-TTS) and lie as small ogg files in `game/assets/voice/ta`.
The game only plays files; no voice program is needed to play.

New lines: add `f`, `m` or `b` (both), a tab, the English text exactly as the game says it, a tab, the Tamil sentence. Write numbers as words.
1. Unpack `ta.zip` from the "v1-checkpoints-release" of Indic-TTS and run `prepare.py <folder>/ta` once: it makes the paths local and drops what is only for training.
2. `python make.py <folder>/ta` with Python 3.11, torch and `coqui-tts` 0.24. Lines that exist already are left alone.
