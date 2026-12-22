import SwiftUI

struct ContentView: View {
    @StateObject private var game = TetrisGame()

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.08, green: 0.10, blue: 0.18), Color(red: 0.16, green: 0.18, blue: 0.30)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                header

                HStack(alignment: .top, spacing: 12) {
                    boardView
                        .padding(8)
                        .background(Color.black.opacity(0.25))
                        .clipShape(RoundedRectangle(cornerRadius: 14))

                    VStack(spacing: 12) {
                        infoCard(title: "СЧЁТ", value: "\(game.score)")
                        infoCard(title: "ЛИНИИ", value: "\(game.lines)")
                        infoCard(title: "УРОВЕНЬ", value: "\(game.level)")
                        nextPieceCard
                        Spacer()
                    }
                    .frame(width: 110)
                }
                .padding(.horizontal, 12)

                controls
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
            }
            .padding(.top, 8)

            if game.isGameOver {
                overlayMessage(title: "Игра окончена", subtitle: "Счёт: \(game.score)", button: "Играть снова") {
                    game.startNewGame()
                }
            } else if game.isPaused {
                overlayMessage(title: "Пауза", subtitle: "Нажмите, чтобы продолжить", button: "Продолжить") {
                    game.togglePause()
                }
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("TETRIS")
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Text("Простой и понятный")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
            Button(action: { game.togglePause() }) {
                Image(systemName: game.isPaused ? "play.fill" : "pause.fill")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            Button(action: { game.startNewGame() }) {
                Image(systemName: "arrow.clockwise")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.horizontal, 16)
    }

    private var boardView: some View {
        GeometryReader { geo in
            let cell = min(geo.size.width / CGFloat(TetrisGame.cols), geo.size.height / CGFloat(TetrisGame.rows))
            let boardW = cell * CGFloat(TetrisGame.cols)
            let boardH = cell * CGFloat(TetrisGame.rows)
            let xOffset = (geo.size.width - boardW) / 2
            let yOffset = (geo.size.height - boardH) / 2

            ZStack(alignment: .topLeading) {
                // grid background
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(red: 0.05, green: 0.06, blue: 0.10))

                ForEach(0..<TetrisGame.rows, id: \.self) { r in
                    ForEach(0..<TetrisGame.cols, id: \.self) { c in
                        let color = game.cellColor(row: r, col: c)
                        let ghost = game.isGhostCell(row: r, col: c)
                        ZStack {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(color ?? (ghost ? Color.white.opacity(0.08) : Color.white.opacity(0.04)))
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(Color.white.opacity(color == nil ? 0.06 : 0.25), lineWidth: 1)
                            if let color = color {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(
                                        LinearGradient(colors: [color.opacity(0.95), color.opacity(0.65)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                    )
                                    .padding(2)
                            } else if ghost {
                                RoundedRectangle(cornerRadius: 3)
                                    .stroke(Color.white.opacity(0.18), lineWidth: 1)
                                    .padding(3)
                            }
                        }
                        .frame(width: cell - 2, height: cell - 2)
                        .position(x: xOffset + CGFloat(c) * cell + cell / 2,
                                  y: yOffset + CGFloat(r) * cell + cell / 2)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 20)
                    .onEnded { value in
                        let h = value.translation.width
                        let v = value.translation.height
                        if abs(h) > abs(v) {
                            if h > 0 { game.moveRight() } else { game.moveLeft() }
                        } else {
                            if v > 0 { game.softDrop() } else { game.rotate() }
                        }
                    }
            )
            .onTapGesture {
                game.rotate()
            }
        }
        .aspectRatio(CGFloat(TetrisGame.cols) / CGFloat(TetrisGame.rows), contentMode: .fit)
    }

    private func infoCard(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2.bold())
                .foregroundStyle(.white.opacity(0.65))
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var nextPieceCard: some View {
        VStack(spacing: 8) {
            Text("СЛЕД.")
                .font(.caption2.bold())
                .foregroundStyle(.white.opacity(0.65))
            NextPieceView(type: game.next)
                .frame(width: 72, height: 72)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var controls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                controlButton(icon: "arrow.left", label: "Влево", color: Color.white.opacity(0.14)) { game.moveLeft() }
                controlButton(icon: "arrow.rotate.right", label: "Поворот", color: Color.blue.opacity(0.35)) { game.rotate() }
                controlButton(icon: "arrow.right", label: "Вправо", color: Color.white.opacity(0.14)) { game.moveRight() }
            }
            HStack(spacing: 12) {
                controlButton(icon: "arrow.down", label: "Ниже", color: Color.white.opacity(0.14)) { game.softDrop() }
                controlButton(icon: "arrow.down.to.line", label: "Сброс", color: Color.orange.opacity(0.40)) { game.hardDrop() }
            }
            Text("Свайпы: ← → ↓ • Тап/свайп вверх = поворот")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.55))
                .padding(.top, 2)
        }
    }

    private func controlButton(icon: String, label: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .bold))
                Text(label)
                    .font(.caption2.bold())
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 62)
            .background(color)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func overlayMessage(title: String, subtitle: String, button: String, action: @escaping () -> Void) -> some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(title)
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.85))
                Button(action: action) {
                    Text(button)
                        .font(.headline.bold())
                        .foregroundStyle(.black)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.yellow)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(.top, 6)
            }
            .padding(28)
            .background(Color(red: 0.14, green: 0.16, blue: 0.24))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.white.opacity(0.15), lineWidth: 1)
            )
            .padding(24)
        }
    }
}

struct NextPieceView: View {
    let type: Tetromino

    var body: some View {
        let blocks = type.rotations[0]
        let rows = (blocks.map { $0.0 }.max() ?? 0) + 1
        let cols = (blocks.map { $0.1 }.max() ?? 0) + 1
        GeometryReader { geo in
            let cell = min(geo.size.width / CGFloat(max(cols, 4)), geo.size.height / CGFloat(max(rows, 4)))
            let totalW = CGFloat(cols) * cell
            let totalH = CGFloat(rows) * cell
            let ox = (geo.size.width - totalW) / 2
            let oy = (geo.size.height - totalH) / 2
            ZStack(alignment: .topLeading) {
                ForEach(0..<blocks.count, id: \.self) { i in
                    let b = blocks[i]
                    RoundedRectangle(cornerRadius: 3)
                        .fill(type.color)
                        .frame(width: cell - 2, height: cell - 2)
                        .position(x: ox + CGFloat(b.1) * cell + cell / 2,
                                  y: oy + CGFloat(b.0) * cell + cell / 2)
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
