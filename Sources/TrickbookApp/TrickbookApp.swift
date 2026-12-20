import SwiftUI

extension Notification.Name {
    static let newTrick = Notification.Name("Trickbook.newTrick")
    static let practiceTricks = Notification.Name("Trickbook.practice")
}

@main
struct TrickbookApp: App {
    @StateObject private var store = LibraryStore()

    var body: some Scene {
        WindowGroup("Trickbook") {
            RootView()
                .environmentObject(store)
                .frame(minWidth: 980, minHeight: 620)
        }
        .defaultSize(width: 1200, height: 780)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Trick") {
                    NotificationCenter.default.post(name: .newTrick, object: nil)
                }
                .keyboardShortcut("n")
                Button("Practice") {
                    NotificationCenter.default.post(name: .practiceTricks, object: nil)
                }
                .keyboardShortcut("p")
            }
        }
        Settings {
            SettingsView()
                .environmentObject(store)
        }
    }
}
