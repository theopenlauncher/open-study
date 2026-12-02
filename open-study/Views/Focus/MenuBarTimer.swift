//
//  MenuBarTimer.swift
//  open-study
//
//  Shows the live Pomodoro countdown in the system menu bar while a session
//  is running or paused, so it stays visible when Open Study is behind other
//  apps. Its menu mirrors the Timer commands.
//

import SwiftUI
import AppKit

/// Menu bar status item for the app-wide timer. Inserted only while a session
/// is active (or a finished phase is waiting on the user), and only when the
/// user hasn't turned it off in Settings.
struct MenuBarTimerScene: Scene {
    let engine: PomodoroEngine
    let router: AppRouter
    @AppStorage(PrefKey.showMenuBarTimer) private var showMenuBarTimer = true

    private var isInserted: Binding<Bool> {
        // The setter is a no-op: visibility follows the engine and the setting.
        Binding(get: { showMenuBarTimer && (engine.isActive || engine.prompt != nil) }, set: { _ in })
    }

    var body: some Scene {
        MenuBarExtra(isInserted: isInserted) {
            MenuBarTimerMenu(engine: engine, router: router)
        } label: {
            MenuBarTimerLabel(engine: engine)
        }
        .menuBarExtraStyle(.menu)
    }
}

private struct MenuBarTimerLabel: View {
    let engine: PomodoroEngine

    private var symbol: String {
        if engine.prompt != nil { return "bell" }
        if engine.state == .paused { return "pause.circle" }
        return engine.phase == .focus ? "timer" : "cup.and.saucer"
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
            if engine.prompt == nil {
                // Monospaced digits keep the item from jittering in width every second.
                Text(Fmt.clock(engine.remaining)).monospacedDigit()
            }
        }
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        if engine.prompt != nil { return "Open Study timer: next phase ready" }
        let minutes = Int((engine.remaining / 60).rounded(.up))
        let status = engine.state == .paused ? "paused" : "\(minutes) minutes remaining"
        return "Open Study \(engine.phase.title), \(status)"
    }
}

private struct MenuBarTimerMenu: View {
    let engine: PomodoroEngine
    let router: AppRouter
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if let prompt = engine.prompt {
            Text("\(prompt.finished.title) finished")
            Button(prompt.next == .focus ? "Start Session \(prompt.sessionNumber)"
                                         : "Start \(prompt.nextMinutes)-min Break") {
                engine.acceptPrompt()
            }
            if prompt.next != .focus {
                Button("Skip Break") { engine.skipBreakFromPrompt() }
            }
            Button("Later") { engine.dismissPrompt() }
        } else {
            Text(statusLine)
            if !engine.taskTitle.isEmpty {
                Text(engine.taskTitle)
            }
            Divider()
            Button(engine.isRunning ? "Pause" : "Resume") { engine.toggle() }
            Button("Reset") { engine.reset() }
            Button("Skip to Next Phase") { engine.skip() }
        }
        Divider()
        Button("Open Focus Mode") {
            showMainWindow()
            router.selection = .focus
        }
        Button("Show Open Study") { showMainWindow() }
    }

    private var statusLine: String {
        let time = Fmt.clock(engine.remaining)
        return engine.state == .paused ? "\(engine.phase.title) · Paused at \(time)"
                                       : "\(engine.phase.title) · \(time) left"
    }

    /// Brings the existing main window forward, or opens one if it was closed.
    private func showMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        let main = NSApp.windows.first { $0.identifier?.rawValue.hasPrefix("main") == true }
        if let main {
            if main.isMiniaturized { main.deminiaturize(nil) }
            main.makeKeyAndOrderFront(nil)
        } else {
            openWindow(id: "main")
        }
    }
}
