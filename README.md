# busy_button

A button that shows it is working and ignores a second tap. One widget, no dependencies.

[![CI](https://github.com/edura-labs/busy_button/actions/workflows/ci.yml/badge.svg)](https://github.com/edura-labs/busy_button/actions/workflows/ci.yml)
[![Licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](https://github.com/edura-labs/busy_button/blob/main/LICENSE)

| Fails, then works | Any kind of button |
| --- | --- |
| <img alt="A payment fails, is tried again, and ends with a tick" width="240" src="https://raw.githubusercontent.com/edura-labs/busy_button/main/doc/send_light.webp"> | <img alt="Every kind of button with its spinner, and one that is not from this package" width="240" src="https://raw.githubusercontent.com/edura-labs/busy_button/main/doc/kinds_light.webp"> |
| <img alt="A payment fails, is tried again, and ends with a tick, in dark mode" width="240" src="https://raw.githubusercontent.com/edura-labs/busy_button/main/doc/send_dark.webp"> | <img alt="Every kind of button with its spinner, and one that is not from this package, in dark mode" width="240" src="https://raw.githubusercontent.com/edura-labs/busy_button/main/doc/kinds_dark.webp"> |

```dart
BusyButton(
  onPressed: () => api.send(payment),
  child: const Text('Send'),
)
```

The button shows a spinner until the future completes. There is no loading flag to keep.

## What it does

- **Nothing is sent twice.** A second tap is ignored, even one that comes before the spinner is on the screen, and so is
  the Enter key.
- **Keeps its size and its colours.** Nothing around it moves, and it does not turn grey.
- **Is the button of the platform.** A Cupertino button on iOS and macOS, and a Material button elsewhere.
- **Works in any button** of your own, such as an icon button or one from your design system.
- **Shows how it ended**, when you ask for it: a tick when it worked. It shakes when it did not.
- **Reads well.** Screen readers hear that it is busy, and when it is done.

## Use

| Option | Default | What it does |
| --- | --- | --- |
| `kind` | `filled` | How much it stands out: `filled`, `tonal`, `outlined` or `plain` |
| `busy` | false | Makes it busy from outside, for work that was started elsewhere |
| `busyChild` | none | Shown beside the spinner, such as `Text('Sending…')` |
| `spinner` | the platform's | A spinner of your own |
| `spinnerSize` | 18 | How wide and high the spinner and the tick are |
| `atLeast` | 300 ms | The least time the spinner is shown, so it does not flash |
| `doneFor` | zero | How long a tick is shown after it worked |
| `doneChild` | a tick | Shown instead of the tick |
| `shake` | true | Whether it shakes when it fails. Never with reduced motion on |
| `duration` | 200 ms | How long the change between label and spinner takes |
| `color`, `foregroundColor` | the theme's | The colours of the button and its label |
| `padding`, `borderRadius` | the platform's | Its shape |
| `busyLabel`, `doneLabel` | in English | What screen readers say |
| `platform` | the theme's | Whose look it has |
| `builder` | none | Any other button |

### When it fails

Return false, or let the error through. The button shakes, and can be pressed again:

```dart
BusyButton(
  doneFor: const Duration(seconds: 1),
  onPressed: () async {
    try {
      await api.send(payment);
      return true;
    } on ApiException catch (error) {
      showMessage(error.message);
      return false;
    }
  },
  child: const Text('Send'),
)
```

**Only set `doneFor` when a failure returns false or throws.** If your code catches the error and returns nothing, the
button cannot know, and the tick would say that it worked.

### In your own button

Give your button both the `onPressed` and the `child` that are passed in:

```dart
BusyButton(
  onPressed: upload,
  builder: (context, onPressed, child) => IconButton(onPressed: onPressed, icon: child),
  child: const Icon(Icons.cloud_upload),
)
```

## Good to know

- **It guards one button.** The server should still refuse a payment it already has, for a lost connection for example.
- **An error that is let through goes where it always goes**, such as to your crash reports.
- **In an app without Flutter's own Material theme**, such as one on `material_ui`, use `builder` with the buttons of
  that app.
- **A spinner never rests**, so in a widget test `pumpAndSettle` ends only when the action is done.

Works on Android, iOS, web, macOS, Windows and Linux, with Flutter 3.27 and later.
