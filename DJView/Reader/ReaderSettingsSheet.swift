import SwiftUI

struct ReaderSettingsSheet: View {
    let model: ReaderModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Раскладка") {
                    Picker("Режим", selection: Binding(
                        get: { model.mode },
                        set: { model.setMode($0) }
                    )) {
                        Text("Автоматически").tag(PageLayoutMode.automatic)
                        Text("Страница = страница").tag(PageLayoutMode.spread)
                        Text("Скан-разворот").tag(PageLayoutMode.splitSpread)
                    }
                    .pickerStyle(.inline)
                }

                Section {
                    Text("Логических страниц: \(model.logicalPages.count)")
                        .foregroundStyle(.secondary)
                    Toggle("Две страницы на экране", isOn: Binding(
                        get: { model.isTwoPage },
                        set: { model.setTwoPage($0) }
                    ))
                }
            }
            .navigationTitle("Настройки чтения")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }
}
