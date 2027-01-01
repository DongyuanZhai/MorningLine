import AppKit

/// The settings helper runs an NSAlert without a storyboard or the usual Edit menu.
@MainActor
final class KeyEntry: NSView, NSTextFieldDelegate {
    let field = NSSecureTextField()
    let pasteButton = NSButton(title: "粘贴密钥", target: nil, action: nil)
    let feedback = NSTextField(labelWithString: "")
    private weak var saveButton: NSButton?
    private let readClipboard: () -> String?
    private static let hint = "可按 ⌘V 粘贴，密钥会以圆点显示。"

    init(saveButton: NSButton, readClipboard: @escaping () -> String? = {
        NSPasteboard.general.string(forType: .string)
    }) {
        self.saveButton = saveButton
        self.readClipboard = readClipboard
        super.init(frame: NSRect(x: 0, y: 0, width: 316, height: 54))

        field.placeholderString = "sk-proj-…"
        field.setAccessibilityLabel("OpenAI 项目密钥")
        field.allowsEditingTextAttributes = false
        field.cell?.isScrollable = true
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.delegate = self

        // The button also handles the shortcut if the alert owns keyboard focus.
        pasteButton.target = self
        pasteButton.action = #selector(pasteKey(_:))
        pasteButton.keyEquivalent = "v"
        pasteButton.keyEquivalentModifierMask = [.command]
        feedback.font = .systemFont(ofSize: 12)
        [field, pasteButton, feedback].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            addSubview($0)
        }
        NSLayoutConstraint.activate([
            field.leadingAnchor.constraint(equalTo: leadingAnchor),
            field.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            field.heightAnchor.constraint(equalToConstant: 26),
            pasteButton.leadingAnchor.constraint(equalTo: field.trailingAnchor, constant: 9),
            pasteButton.trailingAnchor.constraint(equalTo: trailingAnchor),
            pasteButton.centerYAnchor.constraint(equalTo: field.centerYAnchor),
            feedback.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            feedback.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            feedback.topAnchor.constraint(equalTo: field.bottomAnchor, constant: 7)
        ])
        validateInput()
    }

    required init?(coder: NSCoder) { fatalError("Use init(saveButton:readClipboard:)") }

    // Allow the Edit menu's explicit action target while NSAlert runs its modal loop.
    @objc var worksWhenModal: Bool { true }

    func makeMenu() -> NSMenu {
        let bar = NSMenu()
        let app = NSMenu(title: "晨线设置")
        app.addItem(withTitle: "退出晨线设置", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        bar.addItem(withTitle: app.title, action: nil, keyEquivalent: "").submenu = app
        let edit = NSMenu(title: "编辑")
        edit.addItem(withTitle: "粘贴密钥", action: #selector(pasteKey(_:)), keyEquivalent: "v").target = self
        edit.addItem(withTitle: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        bar.addItem(withTitle: edit.title, action: nil, keyEquivalent: "").submenu = edit
        return bar
    }

    private static func formatOK(_ text: String) -> Bool {
        text.range(of: #"\Ask-proj-[a-zA-Z0-9_-]{15,480}\z"#, options: .regularExpression) != nil
    }

    private func showError(_ message: String) {
        feedback.stringValue = message
        feedback.textColor = .systemOrange
        saveButton?.isEnabled = false
    }

    @objc private func pasteKey(_ sender: Any?) {
        // Only read on explicit paste. Never display clipboard text in a status or a log.
        guard let value = readClipboard()?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty else {
            showError("没读到文本，请重新复制或检查粘贴权限。")
            return
        }
        guard Self.formatOK(value) else {
            showError("请复制完整的项目密钥，不能用省略号代替。")
            return
        }
        window?.makeFirstResponder(field)
        field.stringValue = value
        field.currentEditor()?.selectedRange = NSRange(location: value.utf16.count, length: 0)
        validateInput()
    }

    func controlTextDidChange(_ obj: Notification) { validateInput() }

    private func validateInput() {
        let text = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty && !Self.formatOK(text) {
            showError("请输入完整的 sk-proj- 开头的项目密钥。")
            return
        }
        feedback.stringValue = text.isEmpty ? Self.hint : "密钥格式正确，尚未联网验证。"
        feedback.textColor = .secondaryLabelColor
        saveButton?.isEnabled = !text.isEmpty
    }

    func takeValue() -> String? {
        let value = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        field.stringValue = ""
        guard saveButton?.isEnabled == true, Self.formatOK(value) else { return nil }
        return value
    }
}
