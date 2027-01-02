import SwiftUI

/// The lot, with the vehicles that are still in it.
struct TrafficBoard: View {
    let size: Int
    let vehicles: [Vehicle]
    let isInLot: [Bool]
    /// How far each vehicle goes before it bumps into something, and how often it did.
    var bumps: [Int: Int] = [:]
    var room: (Int) -> Int = { _ in 0 }
    /// The vehicle that a hint points at.
    var hint: Int?
    let cellSize: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<size, id: \.self) { _ in
                    HStack(spacing: 0) {
                        ForEach(0..<size, id: \.self) { _ in CellShape(color: theme.emptyCell, size: cellSize) }
                    }
                }
            }
            ForEach(vehicles.indices, id: \.self) { index in
                if isInLot[index] { vehicle(index) }
            }
        }
        .frame(width: cellSize * CGFloat(size), height: cellSize * CGFloat(size), alignment: .topLeading)
    }

    private func vehicle(_ index: Int) -> some View {
        let vehicle = vehicles[index], step = vehicle.heading.step
        let back = CGFloat(vehicle.length - 1) / 2
        let way = CGSize(width: step.col, height: step.row)
        // Just enough to touch what's in the way.
        let bump = (CGFloat(room(index)) + 0.1) * cellSize
        // Past the edge of the lot, wherever it is.
        let out = CGFloat(vehicle.path(size: size).count + vehicle.length) * cellSize
        return VehicleView(vehicle: vehicle, cellSize: cellSize, isMarked: hint == index)
            .keyframeAnimator(initialValue: 0, trigger: bumps[index] ?? 0) { view, distance in
                view.offset(way * (Motion.isMinimal ? 0 : distance))
            } keyframes: { _ in
                CubicKeyframe(bump, duration: 0.1)
                CubicKeyframe(0, duration: 0.18)
            }
            .position(
                x: (CGFloat(vehicle.col) + 0.5 - CGFloat(step.col) * back) * cellSize,
                y: (CGFloat(vehicle.row) + 0.5 - CGFloat(step.row) * back) * cellSize
            )
            .transition(Motion.isMinimal ? .identity : .asymmetric(
                insertion: .opacity, removal: .offset(way * out).combined(with: .opacity)
            ))
            // Without this, it would drive out behind the empty cells.
            .zIndex(hint == index ? 2 : 1)
    }
}

private func * (way: CGSize, distance: CGFloat) -> CGSize {
    CGSize(width: way.width * distance, height: way.height * distance)
}

/// A van or bus from above, with an arrow at the front.
struct VehicleView: View {
    let vehicle: Vehicle
    let cellSize: CGFloat
    var isMarked = false
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiates

    var body: some View {
        let length = CGFloat(vehicle.length)
        let angle = Angle.degrees(Double(vehicle.heading.rawValue) * 90)
        let color = theme.block(vehicle.color)
        ZStack {
            VehicleBody(color: color, unit: cellSize)
            if isMarked {
                RoundedRectangle(cornerRadius: cellSize * 0.26, style: .continuous)
                    .stroke(theme.text, lineWidth: 3)
            }
            Image(systemName: "chevron.up")
                .font(.system(size: cellSize * 0.36, weight: .black))
                .foregroundStyle(theme.ink(on: color))
                .offset(y: -(length - 1) / 2 * cellSize)
            if theme.isGrey || differentiates {
                Text("\(vehicle.color + 1)")
                    .font(.system(size: cellSize * 0.46, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.ink(on: color))
                    .rotationEffect(-angle)
                    .offset(y: cellSize * 0.5)
            }
        }
        .frame(width: cellSize, height: cellSize * length)
        .rotationEffect(angle)
        // Turned vehicles still take up their own length.
        .frame(
            width: cellSize * (vehicle.heading.step.col == 0 ? 1 : length),
            height: cellSize * (vehicle.heading.step.row == 0 ? 1 : length)
        )
    }
}

/// The shape of a vehicle in the theme's style. It fills its frame.
private struct VehicleBody: View {
    let color: Color
    /// The width of the vehicle.
    let unit: CGFloat
    @Environment(\.theme) private var theme

    var body: some View {
        let outline = RoundedRectangle(cornerRadius: unit * max(0.1, theme.blockStyle.cornerRadius), style: .continuous)
        ZStack {
            if theme.blockStyle == .neon {
                // Hides the grid behind it.
                outline.fill(theme.board)
                outline.fill(color.opacity(0.28))
                outline.strokeBorder(color, lineWidth: unit * 0.07)
            } else {
                outline.fill(color.gradient)
                outline.strokeBorder(.black.opacity(0.2), lineWidth: 1)
            }
        }
        .padding(unit * 0.06)
    }
}

private extension Theme {
    /// For writing on a color. It's light on dim ones, such as Dark's greys.
    func ink(on color: Color) -> Color {
        if blockStyle == .neon { return color }
        let parts = color.resolve(in: EnvironmentValues())
        let brightness = 0.3 * parts.red + 0.59 * parts.green + 0.11 * parts.blue
        return isDark && brightness < 0.45 ? .white.opacity(0.9) : background.opacity(0.8)
    }
}

/// The line of people, and the stops they get on at.
struct TrafficTray: View {
    let game: TrafficGame
    let width: CGFloat
    /// How many rows of people to show.
    let rows: Int
    @Environment(\.theme) private var theme

    var body: some View {
        let stopWidth = TrafficLayout.stopWidth(stops: game.stops, in: width)
        VStack(spacing: 8) {
            line
            HStack(spacing: TrafficLayout.stopGap) {
                ForEach(0..<game.stops, id: \.self) { stop in
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(theme.text.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        if let parked = game.state.parked[stop] {
                            ParkedView(vehicle: game.vehicles[parked.vehicle], riders: parked.riders, width: stopWidth - 4)
                                .id(parked.vehicle)
                                .transition(Motion.isMinimal ? .identity : .asymmetric(
                                    insertion: .offset(y: 24).combined(with: .opacity),
                                    removal: .offset(y: -30).combined(with: .opacity)
                                ))
                        }
                    }
                    .frame(width: stopWidth, height: TrafficLayout.stopHeight)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var line: some View {
        let space = TrafficLayout.person + 2
        let perRow = max(1, Int(width / space))
        let first = game.state.boarded
        return ZStack(alignment: .topLeading) {
            ForEach(first..<min(game.line.count, first + perRow * rows), id: \.self) { person in
                let place = person - first
                PersonView(color: game.line[person], isFirst: place == 0)
                    .position(x: (CGFloat(place % perRow) + 0.5) * space, y: (CGFloat(place / perRow) + 0.5) * space)
                    .transition(Motion.isMinimal ? .identity : .asymmetric(
                        insertion: .opacity,
                        removal: place == 0 ? .offset(y: 26).combined(with: .opacity) : .opacity
                    ))
                    // Fades to the next row up, instead of flying across the others.
                    .id([person, place / perRow])
            }
        }
        .frame(width: CGFloat(perRow) * space, height: CGFloat(rows) * space, alignment: .topLeading)
    }

    private var label: String {
        let free = game.state.parked.filter { $0 == nil }.count
        guard game.peopleLeft > 0 else { return "Nobody left in line" }
        return "First in line is color \(game.line[game.state.boarded] + 1). \(free) of \(game.stops) stops free."
    }
}

private struct PersonView: View {
    let color: Int
    let isFirst: Bool
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiates

    var body: some View {
        let size = TrafficLayout.person
        ZStack {
            BlockView(color: theme.block(color), size: size, isRound: true)
            Group {
                if theme.isGrey || differentiates {
                    Text("\(color + 1)").font(.system(size: size * 0.62, weight: .bold, design: .rounded))
                } else {
                    Image(systemName: "person.fill").font(.system(size: size * 0.5))
                }
            }
            .foregroundStyle(theme.ink(on: theme.block(color)))
        }
        .overlay { if isFirst { Circle().stroke(theme.text, lineWidth: 2).padding(-1) } }
    }
}

/// A vehicle at a stop, with a dot for each seat.
private struct ParkedView: View {
    let vehicle: Vehicle
    let riders: Int
    let width: CGFloat
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiates

    var body: some View {
        let color = theme.block(vehicle.color), ink = theme.ink(on: color)
        ZStack {
            VehicleBody(color: color, unit: width)
            VStack(spacing: 2) {
                Group {
                    if theme.isGrey || differentiates {
                        Text("\(vehicle.color + 1)").font(.system(size: 13, weight: .bold, design: .rounded))
                    } else {
                        Image(systemName: "chevron.up").font(.system(size: 9, weight: .black))
                    }
                }
                .foregroundStyle(ink)
                .frame(height: 14)
                ForEach(0..<vehicle.length, id: \.self) { row in
                    HStack(spacing: 3) {
                        ForEach(0..<2, id: \.self) { side in
                            Circle()
                                .fill(ink.opacity(row * 2 + side < riders ? 1 : 0))
                                .strokeBorder(ink, lineWidth: 1)
                                .frame(width: 8, height: 8)
                        }
                    }
                }
            }
        }
        .frame(width: width, height: vehicle.length == 2 ? 44 : TrafficLayout.stopHeight - 4)
    }
}

/// A small lot, for the home screen.
struct TrafficPicture: View {
    var body: some View {
        TrafficBoard(
            size: 3, vehicles: [
                Vehicle(row: 0, col: 0, heading: .up, length: 3, color: 0),
                Vehicle(row: 0, col: 2, heading: .right, length: 2, color: 5),
                Vehicle(row: 2, col: 1, heading: .down, length: 2, color: 2),
            ],
            isInLot: [true, true, true], cellSize: 23
        )
    }
}
