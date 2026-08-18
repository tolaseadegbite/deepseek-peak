# DeepSeek Peak

A bar widget for [Omarchy](https://omarchy.org) that shows the current
[DeepSeek API](https://api-docs.deepseek.com/quick_start/pricing) pricing tier —
peak or off-peak — with a live countdown to the next change, the per-model rate
matrix, and a 24-hour timeline of the peak windows.

## Preview

![DeepSeek Peak widget](preview.png)

## Features

- **Badge** — a dot + `DS PEAK` label. The dot pulses while peak pricing is active.
- **Countdown** — time until prices switch between peak and off-peak.
- **Rate matrix** — current ("NOW") and upcoming ("NEXT STATE") input/output
  prices for DeepSeek V4 Flash and V4 Pro, per 1M tokens.
- **Timeline** — 24-hour bar highlighting the peak windows and a pin marking the
  current time.
- **Tooltips** — hover the badge or any dropdown element for explanations,
  including the full cache-hit / cache-miss / output breakdown per model.
- **Timezone-aware** — peak windows are defined in UTC and converted to your
  local time automatically.

## Install

```bash
omarchy plugin add https://github.com/tolaseadegbite/deepseek-peak.git --enable
```

This clones the plugin into `~/.config/omarchy/plugins/deepseek.peak/` and adds
it to your bar's right section. Move it with `omarchy bar move`, or add it
manually under any section in `~/.config/omarchy/shell.json`:

```json
"right": [ { "id": "deepseek.peak" } ]
```

Restart the shell with `omarchy-restart-shell` if the widget does not appear.

## Usage

Click the badge to open the dropdown. Hover any element to see a tooltip.

## Pricing

Prices per 1M tokens (USD). Input pricing is split into **cache hit**
(repeating, previously-seen context) and **cache miss** (fresh input).

| Model | Tier | Input (cache hit) | Input (cache miss) | Output |
|---|---|---|---|---|
| V4 Flash | Peak | $0.014 | $0.44 | $1.32 |
| V4 Flash | Off-peak | $0.007 | $0.22 | $0.66 |
| V4 Pro | Peak | $0.044 | $1.32 | $3.96 |
| V4 Pro | Off-peak | $0.022 | $0.66 | $1.98 |

> Prices and peak hours change at DeepSeek's discretion. Verify current rates at
> the [pricing page](https://api-docs.deepseek.com/quick_start/pricing).

## Peak windows

Peak pricing is active during these **UTC** windows, converted to local time
for display and countdown:

- **01:00–04:00 UTC**
- **06:00–10:00 UTC**

The widget is a git repo plugin. Updating is a normal `omarchy plugin update`.

## Customizing

The peak windows and prices are hardcoded for simplicity. To change them, edit
`PeakChecker.js`:

- Peak windows: the `60/240` and `360/600` boundaries at the top of
  `getDetails()` (UTC minutes).
- Prices: the `pricing` object near the bottom of `getDetails()`.

Saving a file under `~/.config/omarchy/plugins/` reloads the plugin
automatically.

## Requirements

- Omarchy (Quickshell-based shell)
- A DeepSeek account is **not** required — the widget is offline and purely
  time-based.

## License

[MIT](LICENSE)