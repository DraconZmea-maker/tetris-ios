import Foundation
import SwiftUI
import Combine

struct Piece {
    let type: Tetromino
    var rotation: Int
    var row: Int
    var col: Int

    var blocks: [(Int, Int)] {
        type.rotations[rotation % type.rotations.count]
    }

    var color: Color { type.color }
}

enum Tetromino: CaseIterable {
    case i, o, t, s, z, j, l

    var color: Color {
        switch self {
        case .i: return Color.cyan
        case .o: return Color.yellow
        case .t: return Color.purple
        case .s: return Color.green
        case .z: return Color.red
        case .j: return Color.blue
        case .l: return Color.orange
        }
    }

    // Each rotation as list of (row, col) offsets relative to piece origin
    var rotations: [[(Int, Int)]] {
        switch self {
        case .i:
            return [
                [(0,0),(0,1),(0,2),(0,3)],
                [(0,0),(1,0),(2,0),(3,0)]
            ]
        case .o:
            return [
                [(0,0),(0,1),(1,0),(1,1)]
            ]
        case .t:
            return [
                [(0,1),(1,0),(1,1),(1,2)],
                [(0,1),(1,1),(1,2),(2,1)],
                [(1,0),(1,1),(1,2),(2,1)],
                [(0,1),(1,0),(1,1),(2,1)]
            ]
        case .s:
            return [
                [(0,1),(0,2),(1,0),(1,1)],
                [(0,1),(1,1),(1,2),(2,2)]
            ]
        case .z:
            return [
                [(0,0),(0,1),(1,1),(1,2)],
                [(0,2),(1,1),(1,2),(2,1)]
            ]
        case .j:
            return [
                [(0,0),(1,0),(1,1),(1,2)],
                [(0,1),(0,2),(1,1),(2,1)],
                [(1,0),(1,1),(1,2),(2,2)],
                [(0,1),(1,1),(2,0),(2,1)]
            ]
        case .l:
            return [
                [(0,2),(1,0),(1,1),(1,2)],
                [(0,1),(1,1),(2,1),(2,2)],
                [(1,0),(1,1),(1,2),(2,0)],
                [(0,0),(0,1),(1,1),(2,1)]
            ]
        }
    }
}

final class TetrisGame: ObservableObject {
    static let rows = 20
    static let cols = 10

    @Published var board: [[Color?]] = Array(repeating: Array(repeating: nil, count: cols), count: rows)
    @Published var current: Piece?
    @Published var next: Tetromino = Tetromino.allCases.randomElement()!
    @Published var score: Int = 0
    @Published var lines: Int = 0
    @Published var level: Int = 1
    @Published var isGameOver: Bool = false
    @Published var isPaused: Bool = false

    private var timer: AnyCancellable?

    init() {
        startNewGame()
    }

    func startNewGame() {
        board = Array(repeating: Array(repeating: nil, count: Self.cols), count: Self.rows)
        score = 0
        lines = 0
        level = 1
        isGameOver = false
        isPaused = false
        next = Tetromino.allCases.randomElement()!
        spawnPiece()
        restartTimer()
    }

    func togglePause() {
        guard !isGameOver else { return }
        isPaused.toggle()
        if isPaused {
            timer?.cancel()
        } else {
            restartTimer()
        }
    }

    private func restartTimer() {
        timer?.cancel()
        let interval = max(0.15, 0.7 - Double(level - 1) * 0.05)
        timer = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tick()
            }
    }

    private func tick() {
        guard !isPaused && !isGameOver else { return }
        moveDown()
    }

    private func spawnPiece() {
        let type = next
        next = Tetromino.allCases.randomElement()!
        let piece = Piece(type: type, rotation: 0, row: 0, col: 3)
        if isValid(piece) {
            current = piece
        } else {
            current = piece
            isGameOver = true
            timer?.cancel()
        }
    }

    private func isValid(_ piece: Piece) -> Bool {
        for (r, c) in piece.blocks {
            let rr = piece.row + r
            let cc = piece.col + c
            if cc < 0 || cc >= Self.cols || rr < 0 || rr >= Self.rows {
                return false
            }
            if board[rr][cc] != nil {
                return false
            }
        }
        return true
    }

    func moveLeft() { moveBy(dr: 0, dc: -1) }
    func moveRight() { moveBy(dr: 0, dc: 1) }

    func moveDown() {
        guard var piece = current, !isPaused, !isGameOver else { return }
        piece.row += 1
        if isValid(piece) {
            current = piece
        } else {
            lockPiece()
        }
    }

    func softDrop() {
        guard !isPaused && !isGameOver else { return }
        moveDown()
        if !isGameOver { score += 1 }
    }

    func hardDrop() {
        guard var piece = current, !isPaused, !isGameOver else { return }
        var drop = 0
        while true {
            var nextPiece = piece
            nextPiece.row += 1
            if isValid(nextPiece) {
                piece = nextPiece
                drop += 1
            } else {
                break
            }
        }
        current = piece
        score += drop * 2
        lockPiece()
    }

    func rotate() {
        guard var piece = current, !isPaused, !isGameOver else { return }
        let oldRotation = piece.rotation
        piece.rotation = (piece.rotation + 1) % piece.type.rotations.count
        // simple wall kicks
        let kicks = [0, -1, 1, -2, 2]
        for kick in kicks {
            var kicked = piece
            kicked.col = piece.col + kick
            if isValid(kicked) {
                current = kicked
                return
            }
        }
        piece.rotation = oldRotation
    }

    private func moveBy(dr: Int, dc: Int) {
        guard var piece = current, !isPaused, !isGameOver else { return }
        piece.row += dr
        piece.col += dc
        if isValid(piece) {
            current = piece
        }
    }

    private func lockPiece() {
        guard let piece = current else { return }
        for (r, c) in piece.blocks {
            let rr = piece.row + r
            let cc = piece.col + c
            if rr >= 0 && rr < Self.rows && cc >= 0 && cc < Self.cols {
                board[rr][cc] = piece.color
            }
        }
        clearLines()
        spawnPiece()
    }

    private func clearLines() {
        var newBoard: [[Color?]] = []
        var cleared = 0
        for row in 0..<Self.rows {
            if board[row].allSatisfy({ $0 != nil }) {
                cleared += 1
            } else {
                newBoard.append(board[row])
            }
        }
        while newBoard.count < Self.rows {
            newBoard.insert(Array(repeating: nil, count: Self.cols), at: 0)
        }
        board = newBoard
        if cleared > 0 {
            lines += cleared
            let points: [Int] = [0, 100, 300, 500, 800]
            score += (points[min(cleared, 4)]) * level
            let newLevel = (lines / 10) + 1
            if newLevel != level {
                level = newLevel
                restartTimer()
            }
        }
    }

    func cellColor(row: Int, col: Int) -> Color? {
        if let piece = current {
            for (r, c) in piece.blocks {
                if piece.row + r == row && piece.col + c == col {
                    return piece.color
                }
            }
        }
        return board[row][col]
    }

    func ghostRowOffset() -> Int {
        guard var piece = current else { return 0 }
        var offset = 0
        while true {
            var nextPiece = piece
            nextPiece.row += 1
            if isValid(nextPiece) {
                piece = nextPiece
                offset += 1
            } else { break }
        }
        return offset
    }

    func isGhostCell(row: Int, col: Int) -> Bool {
        guard let piece = current else { return false }
        let offset = ghostRowOffset()
        guard offset > 0 else { return false }
        for (r, c) in piece.blocks {
            if piece.row + r + offset == row && piece.col + c == col {
                // don't mark as ghost if it's the actual piece cell (shouldn't happen)
                if piece.row + r == row && piece.col + c == col { return false }
                return true
            }
        }
        return false
    }
}
