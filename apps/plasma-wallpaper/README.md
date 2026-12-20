# Pulse of Humanity for Plasma 6

`package/` is a native Plasma 6 wallpaper with the plugin ID
`org.gnujason.pulseofhumanity`. It presents the static Equal Earth map and
four live estimates. The package runs offline with Qt Quick, Qt SVG, and
Plasma's `WallpaperItem`; no web runtime or separate updater is needed.

The ticker samples the wall clock every 200 ms while its item is visible and
uses the population module's formatting. It leaves unchanged text alone and
shows dashes if the clock gives an invalid timestamp. The map raster size
depends on the viewport, not the ticker.

The upper-center number and green, amber, and teal daily counts follow the
web reference. A simple navy gradient replaces backdrop blur, and the
wallpaper omits animated ticks and icons. The three daily metrics stack if
their measured text widths do not fit in one row. On portrait screens the
ticker sits a little lower, closer to the centered map.

## Validate the wallpaper locally

From the repository root, using the installed Qt and Plasma imports:

```sh
qmllint6 apps/plasma-wallpaper/package/contents/ui/main.qml
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
    qmltestrunner6 -input apps/plasma-wallpaper/tests/wallpaper.qml
```

The offscreen tests load the actual wallpaper entry point. Run the wallpaper
test by filename; the separate population test runner does not stage the UI
assets. No plugin installation is needed.

This package is for local validation. `KPlugin.License` is intentionally
omitted pending confirmation of the license declaration and completion of the
[root GPL notice](../../LICENSE), which still contains a placeholder. Resolve
that before redistributing the package.

## Map

From the repository root, regenerate and check the SVG using Node.js:

```sh
node apps/plasma-wallpaper/tools/export-map.mjs
node --test apps/plasma-wallpaper/tests/test-map-export.mjs
```

The export uses the web renderer's Equal Earth projection, continent mapping
and colors, outlines, ocean gradient, and graticule. It decodes the same
[Natural Earth 1:110m topology](../screensaver-web/assets/world-110m.json)
with the vendored TopoJSON client. It closes Fiji and Russia's dateline
fragments at the seam before projection; Antarctica keeps its southern edge.
The generated `package/contents/images/world-map.svg` is self-contained and
needs neither Node.js, TopoJSON, nor a browser.

The [reference screenshot](../../assets/screenshots/version_2.0.png) sets the
artwork's inset and vertical placement. The SVG omits the ticker, backdrop
blur, hover effects, and grain. It fades the ocean to
`#02040a` so the wallpaper can fit the map without stretching or
cropping it and use the same color for any extra screen area. Strokes scale
with the artwork rather than using browser-specific non-scaling strokes.

Made with Natural Earth (public domain), via World Atlas. Retain the
[Natural Earth notice](../screensaver-web/assets/LICENSE-naturalearth.txt) for
the source distribution and include its credit in any future wallpaper package.
The [ISC notice](../screensaver-web/vendor/LICENSE-topojson-client.txt) must stay
with copies of the converter; the wallpaper does not ship that software.

## Population engine

The QML JavaScript module exposes `calculate(timestampMs)` and `format(metrics)`.
Pass a finite epoch timestamp in milliseconds to get the world estimate and UTC
births, deaths, and net change for that timestamp. The result is independent of
previous calls. Formatting matches the web counter without animation smoothing.

`../../shared/population-anchor.json` is authoritative. The bundled anchor
module is generated; do not edit it by hand. The current values are assumptions
we preserve for parity, not independently verified demographic figures. Verify
the underlying methodology separately before changing the baseline for release.

### Validate population

From the repository root, using Node.js and `qmltestrunner6`:

```sh
node apps/plasma-wallpaper/tools/population-parity.mjs
```

The runner checks the generated anchor, executes the existing web model and
formatters, and compares their results with the Plasma module in the Qt engine
offscreen. It samples a non-UTC local timezone to exercise UTC rollover. The
reference vectors are generated in a temporary directory and are not shipped.
Node.js and Qt Quick Test are development tools only; the bundled modules need
neither Node.js, Python, nor a browser.

After an approved contract update, regenerate the Plasma anchor with:

```sh
node apps/plasma-wallpaper/tools/population-parity.mjs --write-anchor
```

Update the web consumer using the repository's existing generation command
before rerunning parity.
