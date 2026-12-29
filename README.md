# Open Grid

A small open source block puzzle for iPhone, written in SwiftUI with no dependencies.

## How to play

- Drag any of the shapes you're offered onto the grid. Shapes can't be rotated.
- Fill a whole row or column to clear it.
- Once you've placed them all, you get more. You start with three at a time, and
  can choose from one to five in Settings.
- Every set can be solved: there's always an order and a place for all of them.
  The exception is one random shape at a time, which would otherwise never end.
- The game ends when none of your remaining shapes fit.

Each block placed scores 1 point. Clearing lines scores 10 × lines², so clearing
two at once (40) beats clearing them one at a time (20).

## Which pieces you get

Choose in Settings:

- **Random**: any piece can come up.
- **Helpful**: mostly pieces that clear the most lines, or help fill them.
- **Starts Easy**: helpful at first, then more and more random until you reach your
  best score.

Each one keeps its own game and best score. A set never has the same piece twice,
unless nothing else fits.

## Grid sizes

Choose a grid from 7×7 to 11×11 in Settings. The shapes change to suit it: small
grids get small shapes, and bigger grids add bigger ones. Each size keeps its own
best score and its own game in progress, so you can switch without losing anything.

## Make your own pieces

In Settings, **Make a Piece** lets you draw a piece up to 5×5, pick its color and
choose whether it can face any direction. It's then dealt as often as any other
piece. Tap a piece in the list to change or delete it.

## Themes

By default the game follows your iPhone's light or dark setting. In Settings you
can also choose Light, Dark, Black, Nord, Dracula, Catppuccin, Gruvbox, Solarized
Light or Solarized Dark. Each theme has its own colors and block style, such as
glowing outlines in Black, bubbles in Catppuccin and arcade pixels in Gruvbox.
Dark uses only dim greys, to give off as little light as possible.

## Play while you watch

The game keeps space at the top of the screen for a picture-in-picture video, with
only the score behind it. In Settings, choose the shape of your video:

- **Wide** keeps the full width clear for a widescreen video.
- **Vertical, left** or **Vertical, right** keeps that corner clear for a vertical
  video, and moves the pieces beside it.

Pieces move farther than your finger, so the whole grid is easy to reach. **Drag
speed** in Settings changes how much farther.

## Run it

You need Xcode 16 or later. The game runs on iOS 17 and up.

1. Open `OpenGrid.xcodeproj`.
2. Choose an iPhone simulator and press Run.

To run it on your own iPhone, select your team under **Signing & Capabilities**
and change the bundle identifier from `com.opengrid.blockpuzzle` to one of your own.

## Test it

The rules don't depend on the interface, so their tests need no simulator:

```bash
swift test
```

## Find your way around

- `OpenGrid/Game`: the rules. Shapes and the grids they suit are in `ShapeFamily.swift`, and scoring is in `GameState.swift`.
- `OpenGrid/Views`: the interface. Add or change themes in `Theme.swift`, and block styles in `BlockView.swift`.
- `OpenGrid/Pages`: the [support](OpenGrid/Pages/Support.md) and [privacy](OpenGrid/Pages/Privacy.md) pages, shown in Settings and linked from the App Store.
- `OpenGrid/TipJar.swift`: the optional tip, an in-app purchase. To take tips in your own version, create a consumable in App Store Connect and put its ID here and in `OpenGrid.storekit`, which stands in for the App Store when you press Run in Xcode.
- `Tests`: tests for the rules.

## Credits

Some themes are based on these color schemes:
[Nord](https://www.nordtheme.com), [Dracula](https://draculatheme.com),
[Catppuccin](https://catppuccin.com), [Gruvbox](https://github.com/morhetz/gruvbox)
and [Solarized](https://ethanschoonover.com/solarized/).

## License

[MIT](LICENSE)
