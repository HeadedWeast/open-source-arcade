# OSA: Open Source Arcade

Classic game ideas for iPhone, free and without ads. It's open source, written in
SwiftUI with no dependencies.

- **Blocks**: place shapes on a grid, and fill rows and columns to clear them.
- **Merge**: drop round pieces into a container, and match them to make bigger ones.
- **2048**: slide numbered tiles, and match them to double them.
- **Network**: turn cables to connect every computer to the server.
- **Mines**: use the numbers to find every mine.
- **Solitaire**: sort the cards by suit, with deals that can always be won.
- **Connect**: join matching dots with paths that fill the whole grid.
- **Fit**: fill the shape with copies of a single piece.
- **Nonograms**: use the numbers to uncover a hidden picture.
- **Traffic**: clear a crowded lot, and pick everyone up in the order they're waiting.
- **Escape**: slide the cars aside, and get yours out of the lot.

Choose a game on the home screen. Settings there has the theme, support and privacy
pages, and an optional tip. Each game has settings of its own too.

Tap the pencil on the home screen to put the games in your own order, hide the ones you don't
play, and sort them into groups. Holding a game has some of the same choices.

Once a day, the app asks the App Store if there's a newer version, and says so on the home screen.
You can turn that off in Settings. There's no server involved apart from Apple's.

## Blocks

### How to play

- Drag any of the shapes you're offered onto the grid. Shapes can't be rotated.
- Fill a whole row or column to clear it.
- Once you've placed them all, you get more. You start with three at a time, and
  can choose from one to five in Settings.
- Every set can be solved: there's always an order and a place for all of them.
  The exception is one random shape at a time, which would otherwise never end.
- The game ends when none of your remaining shapes fit.

Each block placed scores 1 point. Clearing lines scores 10 × lines², so clearing
two at once (40) beats clearing them one at a time (20).

### Which pieces you get

Choose in Settings:

- **Random**: any piece can come up.
- **Helpful**: mostly pieces that work together to fill your gaps, clear several lines or empty
  the grid. Look for the spots they were chosen for.
- **Starts Easy**: helpful at first, then more and more random until you reach your
  best score.

Each one has its own best score. A set never has the same piece twice,
unless nothing else fits.

### Grid sizes

Choose a grid from 7×7 to 11×11 in Settings. The shapes change to suit it: small
grids get small shapes, and bigger grids add bigger ones. Each size keeps its own
best score.

### Make your own pieces

In Settings, **Make a Piece** lets you draw a piece up to 5×5, pick its color and
choose whether it can face any direction. It's then dealt as often as any other
piece. Tap a piece in the list to change or delete it.

### Play while you watch

The game keeps space at the top of the screen for a picture-in-picture video, with
only the score behind it. In Settings, choose the shape of your video:

- **Wide** keeps the full width clear for a widescreen video.
- **Vertical, left** or **Vertical, right** keeps that corner clear for a vertical
  video, and moves the pieces beside it.

Pieces move farther than your finger, so the whole grid is easy to reach. **Drag
speed** in Settings changes how much farther.

## Merge

### How to play

- Slide to aim, and let go to drop the piece. **Next** shows the one after it.
- Two pieces of the same size that touch become one of the next size. A number or
  dots show a piece's size.
- There are 24 sizes. Merging two of the biggest clears them both.
- The game ends when a piece stays above the top of the container.

Making a piece scores 2 points for size 2, and twice as much for each size after that.

### Settings

- **Pieces**: circles in your theme's colors, marked with numbers, dots or
  nothing, or emoji. Tap an emoji to change it. Each size has its own.
- **Rigidity**: from liquid that flows into the gaps, through jelly, to hard.
- **Bounciness**: how much they bounce.
- **Gravity**: how quickly they fall.
- **Container size** and **Which pieces you get**, which each have their own best
  scores.
- **Room for a video**, as in Blocks.

## 2048

- Swipe anywhere to slide every tile as far as it can go that way.
- Two tiles with the same number that meet become one with double the number. Each tile
  can only merge once per swipe.
- After each swipe a new tile appears: usually a 2, and a 4 one time in ten. In Settings,
  choose from 1 to 10 **New tiles per swipe**.
- The undo button takes back your last swipe and its points. It only goes back one swipe,
  and also works when the game has just ended.
- You can keep going after 2048. The game ends when the grid is full and nothing matches.

Each merge scores the number it makes. In Settings, choose a grid from 4×4 to 10×10, and
**Room for a video**, as in Blocks. Each grid size and number of new tiles has its own
best score.

## Network

- Tap a tile to turn it a quarter clockwise. Touch and hold to lock one you're sure of, or
  unlock it.
- Cables light up when they're connected to the server, the stack of three boxes.
- Connect every tile to solve the puzzle. There's just enough cable, with no loops. Some
  puzzles have more than one answer, and any of them counts.

Turning the same tile several times in a row is one move, and when you finish you see the
fewest moves it could take. In Settings, choose a grid from 5×5 to 11×11, whether **Cables
Wrap Around** to the opposite side, and **Room for a video**, as in Blocks.

## Mines

- Tap a tile to open it. A number is how many of the tiles around it have mines.
- Touch and hold to place or remove a flag. The flag button swaps the two, so that a tap
  places a flag and holding opens.
- Tap a number that has all of its flags to open the rest of the tiles around it.
- Open every tile without a mine to win.

Your first tile and the ones around it are always safe. With **No Guessing**, every board can
be finished by logic. In Settings, choose a grid from 8×8 to 14×14, how many mines there are,
and **Room for a video**, as in Blocks. Each combination has its own best time, and the
clock stops while settings are open or you're in another app.

## Solitaire

- Build each suit from ace to king in the spaces at the top left.
- In the columns, put cards on ones that are one higher and the other color. Only a king can
  go in an empty column.
- Tap a card to send it to the best place, or drag it. You can move several at once.
- Tap the pile at the top right for more cards. When it runs out, tap it again to go back
  through them, as often as you like.
- Tap the light bulb for a hint. It marks a card to move, and where to put it.
- Undo goes back as far as you want. Once every card is face up, **Finish** plays the rest.

With **Always Winnable**, the app plays each deal through before you see it, to make sure that
it can be won. A wrong move can still ruin it, so the app keeps checking as you play. When there's
no way to win anymore, it warns you, and offers to go back to just before the wrong move. The
warning only comes when it's certain, so now and then a lost game goes unnoticed for a few moves.
In Settings, choose whether to draw 1 card at a time or 3, and **Room for a video**, as in
Blocks. Each combination has its own best time.

## Connect

- Drag from a dot to the other one with the same number to join them with a path.
- Join every pair and fill the whole grid to solve the puzzle. Paths can't cross. Drawing over
  one cuts it.
- Drag back along a path to shorten it, or from its end to go on with it. Tap a dot to clear its
  path.
- Tap the light bulb for a hint, which draws one of the right paths. Undo goes back as far as
  you want.

There are no levels. The app makes each puzzle when you start it, and only uses ones with exactly
one answer. When you finish, you see the fewest moves it could take. In Settings, choose a grid
from 5×5 to 11×11, and **Room for a video**, as in Blocks.

## Fit

- Each puzzle uses one piece, shown under the grid or beside the video. Fill every open square
  with copies of it to solve the puzzle. The next puzzle uses a different piece.
- Drag across the squares where a piece goes to place it, facing any direction, or flipped. To
  make a T, go back over your own squares and branch off.
- If what you draw isn't the piece, it disappears when you let go.
- Tap a piece to take it back. Undo goes back as far as you want.
- Tap the light bulb for a hint, which places the next piece you could work out, and takes away
  any that are in its way.

There's always a square that can only be filled one way, so you never have to guess. There are no
levels: the app makes each puzzle when you start it. In Settings, choose a grid from 6×6 to 10×10,
the **Biggest piece** you get, from 3 to 5 squares, and **Room for a video**, as in Blocks.

## Nonograms

- The numbers beside each row and above each column are the lengths of its groups of filled
  squares, in order. Groups have at least one empty square between them.
- Tap a square to fill it, or drag to fill several. A drag stays in its row or column. Start on a
  filled square to clear instead.
- Switch to the cross to mark squares you know are empty.
- Tap the light bulb for a hint. It takes away any wrong marks, or else shows what you could work
  out next in one row or column. Undo goes back as far as you want.
- Tap the four squares to choose any puzzle. Each one keeps its progress, and shows its picture
  once it's solved.

There are 100 puzzles: 30 on 8×8, 40 on 10×10 and 30 on 12×12. The pictures were all drawn for
this app, and each can be solved without guessing. In Settings, choose whether to **Cross Off
Finished Lines**, and **Room for a video**, as in Blocks.

To make your own, tap the four squares and choose **Mine**. The creator marks any squares that
can't be worked out from the numbers, and its wand changes the one that helps the most. Share a
finished puzzle as a file, or import one from the Files app. Its picture stays hidden until you
solve it.

## Traffic

- Tap a vehicle to drive it out of the lot. It only goes straight ahead, the way its arrow points,
  so anything in its way has to go first.
- It waits at one of the stops. Whoever is first in line gets on if a vehicle in their color is
  there. Vans take 4 people and buses 6, and they leave once they're full.
- Pick everyone up to solve the puzzle. It's a traffic jam when every stop is taken and the first
  person in line can't get on.
- Tap the light bulb for a hint, which circles the vehicle to send next. It turns into a warning
  sign when there's no way to solve the puzzle anymore, and offers to go back to where there was.
- Undo goes back as far as you want.

There are no levels, and nothing to buy when you're stuck. The app makes each puzzle when you start
it, and checks that it can be solved with 3 stops. In Settings, choose a grid from 6×6 to 10×10, from
3 to 5 **Stops**, where more of them leave room for mistakes, and **Room for a video**, as in Blocks.

## Escape

- Drag a car to slide it along its lane. Cars don't turn, and can't go through each other.
- Get the car with the arrow out of the opening in the wall.
- Sliding a car any distance is one move, and so is sliding the same one again right after. The top
  of the screen has your moves, and the fewest that solve it.
- Tap the light bulb for a hint, which shows the next move on the shortest way out from where you
  are. You can't get stuck for good, because every move can be taken back.

The app makes each puzzle when you need it. It parks cars at random, looks through every way they
can be arranged, and starts at one that's the right number of moves from the exit. In Settings,
choose a grid from 5×5 to 7×7, a **Difficulty**, and **Room for a video**, as in Blocks.

## Changing settings

Changing how a game plays starts a new one, in every game. A warning tells you before you
close the settings, and its **Undo** button changes them back and keeps your game. Settings
that only change how a game looks or feels to control, such as themes, room for a video,
animations, vibration, drag speed and emoji, don't affect it.

## Configs

A config is all of a game's settings together, with a name. In a game's settings, open
**Configs** to save yours, share one as a file, or import one from the Files app. Each
game comes with Weast's Config. Themes, animations and vibration aren't
included.

## Minimal animations

Turn on **Minimal Animations** in any game's settings or on the home screen, and it applies
everywhere. Shapes, tiles and cables move at once, and finished boards don't wait to show the
result. In Merge, pieces drop as fast as you tap, and still fall and roll as usual.

## Vibration

Games vibrate lightly as you play. Turn off **Vibration** in any game's settings or on the home
screen, and it applies everywhere.

## Themes

By default the app follows your iPhone's light or dark setting. In Settings you
can also choose Light, Dark, Black, Nord, Dracula, Catppuccin, Gruvbox, Solarized
Light or Solarized Dark. Each theme has its own colors and block style, such as
glowing outlines in Black, bubbles in Catppuccin and arcade pixels in Gruvbox.
Dark is kept dim, to give off as little light as possible. Under **Piece colors in Dark**, you can
switch its pieces from muted colors to only greys, or to full color. In Traffic, greys get numbers
too, so that you can tell them apart.

The theme in the app's settings is used everywhere. To give a game its own, choose **Only** that game
under **Theme** in its settings. **Use This Theme in Every Game** makes them all the same again.

## Run it

You need Xcode 16 or later. The app runs on iOS 17 and up.

1. Open `OpenSourceArcade.xcodeproj`.
2. Choose an iPhone simulator and press Run.

To run it on your own iPhone, select your team under **Signing & Capabilities**
and change the bundle identifier from `com.opensourcearcade.app` to one of your own.

## Test it

The rules don't depend on the interface, so their tests need no simulator:

```bash
swift test
```

## Find your way around

- `OpenSourceArcade/App`: the home screen, app settings, tips and themes. Add or change themes in `Theme.swift`, and block styles in `BlockView.swift`.
- `OpenSourceArcade/Games/OpenBlocks`: the rules and the interface. Shapes and the grids they suit are in `ShapeFamily.swift`, and scoring is in `GameState.swift`.
- `OpenSourceArcade/Pages`: the [support](OpenSourceArcade/Pages/Support.md) and [privacy](OpenSourceArcade/Pages/Privacy.md) pages, shown in Settings and linked from the App Store.
- `OpenSourceArcade/Games/OpenMerge`: the same for Merge. The physics is in `MergePhysics.swift` for firm pieces, and `MergeLiquid.swift` for soft ones.
- `OpenSourceArcade/Games/Open2048`: the same for 2048. The rules are in `TilesGame.swift`.
- `OpenSourceArcade/Games/OpenNetwork`: the same for Network. Puzzles are made in `NetworkGame.swift`.
- `OpenSourceArcade/Games/OpenMines`: the same for Mines. Boards are made and checked in `MinesMaker.swift`.
- `OpenSourceArcade/Games/Solitaire`: the same for Solitaire. Deals are checked in `SolitaireSolver.swift`.
- `OpenSourceArcade/Games/Connect`: the same for Connect. Puzzles are made in `ConnectMaker.swift`, and checked in `ConnectSolver.swift`.
- `OpenSourceArcade/Games/Fit`: the same for Fit. The pieces are in `FitPieces.swift`. Puzzles are made in `FitMaker.swift`, and checked in `FitSolver.swift`.
- `OpenSourceArcade/Games/Nonograms`: the same for Nonograms. Draw more pictures in `NonogramPictures.swift`. The tests check that each can be solved, with `NonogramSolver.swift`. Puzzles that players draw and share are in `NonogramDrawing.swift`.
- `OpenSourceArcade/Games/Traffic`: the same for Traffic. Puzzles are made in `TrafficMaker.swift`, and checked in `TrafficSolver.swift`.
- `OpenSourceArcade/Games/Escape`: the same for Escape. Puzzles are made in `EscapeMaker.swift`, and solved in `EscapeSolver.swift`.
- `OpenSourceArcade/Shared`: what more than one game's rules need, such as configs in `GameConfig.swift`, and the order of the games in `GameList.swift`.
- `Tests`: tests for each game's rules.

To add a game, make a folder for it in `Games` and add it to `Game` in `ArcadeView.swift`.
Start the names of its saved data with the game's name, and use your own artwork and sounds.
To give it configs, put its settings in a type that follows `GameSettings`.

To take tips in your own version, create a consumable in App Store Connect and put its
ID in `TipJar.swift` and `OpenSourceArcade.storekit`, which stands in for the App Store
when you press Run in Xcode.

## Credits

2048 is based on the [original](https://github.com/gabrielecirulli/2048) by Gabriele Cirulli, with
code and artwork of its own. Network is a new take on a puzzle that's been made many
times since the 1990s, such as NetWalk and
[Net](https://www.chiark.greenend.org.uk/~sgtatham/puzzles/) by Simon Tatham.

Some themes are based on these color schemes:
[Nord](https://www.nordtheme.com), [Dracula](https://draculatheme.com),
[Catppuccin](https://catppuccin.com), [Gruvbox](https://github.com/morhetz/gruvbox)
and [Solarized](https://ethanschoonover.com/solarized/).

## License

[MIT](LICENSE)
