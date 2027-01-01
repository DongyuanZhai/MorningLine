// Offline AppKit regression test. No real clipboard, Keychain or network access.
import AppKit

@main
enum TestKeyEntry {
    @MainActor static func main() {
        let app = NSApplication.shared
        let oldMenu = app.mainMenu
        let alert = NSAlert()
        alert.messageText = "密钥输入测试"
        let save = alert.addButton(withTitle: "保存并启用")
        alert.addButton(withTitle: "取消")
        var reads = 0
        var mock: String?
        let key = KeyEntry(saveButton: save) {
            reads += 1
            return mock
        }
        alert.accessoryView = key
        let window = alert.window
        window.initialFirstResponder = key.field
        let menu = key.makeMenu()
        app.mainMenu = menu
        alert.layout()
        window.contentView?.layoutSubtreeIfNeeded()
        precondition(window.makeFirstResponder(key.field))
        precondition(!save.isEnabled && reads == 0)
        precondition(key.field.bounds.width > 135 && key.pasteButton.bounds.width > 40)
        precondition(key.bounds.contains(key.pasteButton.frame.insetBy(dx: 6, dy: 6)))
        precondition(key.bounds.contains(key.feedback.frame))
        let paste = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [.command],
                                     timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                     characters: "v", charactersIgnoringModifiers: "v",
                                     isARepeat: false, keyCode: 9)!
        mock = "sk-proj-" + String(repeating: "Test_A-2", count: 20)
        let first = mock!
        precondition(menu.performKeyEquivalent(with: paste), "Edit menu did not handle Command+V")
        precondition(key.field.stringValue == first && reads == 1 && save.isEnabled)
        precondition(!key.feedback.stringValue.contains(first))
        print("PASS: startup, focus, layout, Edit menu Command+V, masked status")
        let second = "sk-proj-" + String(repeating: "A", count: 120)
        mock = "  " + second + "\r\n"
        key.pasteButton.performClick(nil)
        precondition(reads == 2 && save.isEnabled && key.field.stringValue == second)
        precondition(key.takeValue() == second && key.field.stringValue.isEmpty)
        print("PASS: paste button, replacement, trimming, extraction")
        for invalid in [nil, "", " ", "sk-proj-abc...123", "sk-proj-…", "a normal sentence", first + "\n" + second] as [String?] {
            mock = invalid
            key.pasteButton.performClick(nil)
            precondition(!save.isEnabled && key.takeValue() == nil)
        }
        key.field.stringValue = first
        key.controlTextDidChange(Notification(name: NSControl.textDidChangeNotification))
        precondition(save.isEnabled)
        key.field.stringValue = ""
        key.controlTextDidChange(Notification(name: NSControl.textDidChangeNotification))
        precondition(!save.isEnabled)
        print("PASS: blank, redacted and multi-key rejection, typing and clearing")
        mock = first
        precondition(key.pasteButton.performKeyEquivalent(with: paste), "Button shortcut disabled")
        precondition(save.isEnabled && key.takeValue() == first)
        if CommandLine.arguments.contains("--modal") {
            // NSMenu may report a handled command without dispatching to its target
            // during a modal session. Check the editor and the actual paste count.
            window.alphaValue = 0
            let exerciseShortcuts = {
                let before = reads
                let commandV = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [.command],
                                                 timestamp: ProcessInfo.processInfo.systemUptime,
                                                 windowNumber: window.windowNumber, context: nil,
                                                 characters: "v", charactersIgnoringModifiers: "v",
                                                 isARepeat: false, keyCode: 9)!
                precondition(key.field.currentEditor() != nil)
                precondition(menu.performKeyEquivalent(with: commandV))
                precondition(reads == before + 1 && key.field.currentEditor()?.string == first)
                mock = second
                precondition(window.performKeyEquivalent(with: commandV))
                precondition(reads == before + 2 && key.field.currentEditor()?.string == second)
                mock = first
                key.pasteButton.performClick(nil)
                precondition(reads == before + 3 && key.field.currentEditor()?.string == first)
                precondition(save.isEnabled && key.field.stringValue == first)
                app.stopModal(withCode: .alertSecondButtonReturn)
            }
            let timer = Timer(timeInterval: 0.2, repeats: false) { _ in
                MainActor.assumeIsolated { exerciseShortcuts() }
            }
            RunLoop.main.add(timer, forMode: .modalPanel)
            precondition(alert.runModal() == .alertSecondButtonReturn)
            print("PASS: menu and window Command+V, button, active editor, modal cancel")
        }
        app.mainMenu = oldMenu
        print("PASS: shortcut fallback, menu teardown")
    }
}
