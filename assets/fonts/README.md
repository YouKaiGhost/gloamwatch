# Font attribution

This project bundles a small **Noto Sans SC** UI subset, copyright Google, under the SIL Open Font License, Version 1.1. The full license is in [OFL.txt](OFL.txt).

The subset was made from the [Google Fonts Noto Sans SC family](https://fonts.google.com/noto/specimen/Noto+Sans+SC) and contains the glyphs used by the Chinese and English interface. Subsetting keeps the browser build small. The source font is variable Noto Sans SC; the bundled subset is generated with FontTools.

After adding new interface text, regenerate it with FontTools installed:

```sh
python3 tools/subset_font.py
```
