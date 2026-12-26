# Japanese iPhone screenshots for 1.08 — framed set

Six opaque RGB PNGs (1320 × 2868) in `ja/`, in display order: together, growth, five squats, calendar, widget, coat. Pale sky background as in the November 18 set, with untouched full-screen captures inside a drawn iPhone frame. The dog standing outside the frame on slide 1 is existing app artwork, not app UI.

- `raw/`: captures from an iPhone 17 Pro Max simulator (iOS 27.0, Japanese, status bar 9:41). `ja-widget.png` is from build 72, the first build with the widget text fix; the other five are from build 71, whose app screens are unchanged in 72.
- The history shown on the growth and calendar slides is sample data in a disposable simulator. Widget targets were set to 5 reps / 20 seconds, which users can choose in the app.
- `contact-ja.png`: overview. `search-preview.png`: 120px per-image preview.
- `release/`: listing, review notes and safe API receipts.

Render from the repository root:

```sh
xcrun swiftc -parse-as-library -module-cache-path .build/ModelTestCache scripts/render_framed_store_screenshots.swift -o .build/render-framed
.build/render-framed
```

Upload uses `scripts/app_store_media.py upload` with `--screenshots` and `--locales ja --skip-preview`. A placement holds at most ten screenshots and old ones stay until replaced, so the first five were uploaded before all six. The app preview, iPad and other-language media were not changed.
