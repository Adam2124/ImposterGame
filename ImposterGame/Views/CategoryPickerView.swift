import SwiftUI

struct CategoryPickerView: View {
    @EnvironmentObject private var viewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    @State private var editingCategory: WordCategory?
    @State private var isCreatingNew = false

    private var filteredBuiltIn: [WordCategory] {
        filter(WordLibrary.builtInCategories)
    }

    private var filteredCustom: [WordCategory] {
        filter(viewModel.customCategories)
    }

    var body: some View {
        NavigationStack {
            List {
                // Random Mix option
                Section {
                    Button {
                        viewModel.selectAllCategories()
                    } label: {
                        HStack(spacing: 14) {
                            categoryIcon("shuffle", hex: "6366F1")
                            VStack(alignment: .leading, spacing: 2) {
                                Text("All Categories (Random Mix)")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text("Draw words from all \(viewModel.allCategories.count) decks")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if viewModel.settings.selectedCategoryIDs.isEmpty {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(AppTheme.primaryAccent)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                // Custom Categories
                Section {
                    ForEach(filteredCustom) { category in
                        categoryRow(category)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    viewModel.deleteCustomCategory(id: category.id)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                Button {
                                    editingCategory = category
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(AppTheme.primaryAccent)
                            }
                    }

                    Button {
                        isCreatingNew = true
                    } label: {
                        Label("Create Custom Category", systemImage: "plus.circle.fill")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(AppTheme.primaryAccent)
                    }
                } header: {
                    Text("Custom Categories")
                }

                // Built-in Categories
                Section {
                    ForEach(filteredBuiltIn) { category in
                        categoryRow(category)
                    }
                } header: {
                    Text("Built-In Library")
                }
            }
            .searchable(text: $searchText, prompt: "Search categories")
            .navigationTitle("Word Categories")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $isCreatingNew) {
                CustomCategoryEditorView(existing: nil) { saved in
                    viewModel.saveCustomCategory(saved)
                }
            }
            .sheet(item: $editingCategory) { category in
                CustomCategoryEditorView(existing: category) { saved in
                    viewModel.saveCustomCategory(saved)
                }
            }
        }
    }

    private func filter(_ categories: [WordCategory]) -> [WordCategory] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return categories }
        return categories.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    private func categoryRow(_ category: WordCategory) -> some View {
        let isSelected = viewModel.settings.selectedCategoryIDs.contains(category.id)
        return Button {
            viewModel.toggleCategorySelection(category.id)
        } label: {
            HStack(spacing: 14) {
                categoryIcon(category.symbol, hex: category.accentHex)

                VStack(alignment: .leading, spacing: 2) {
                    Text(category.name)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("\(category.words.count) words")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? AppTheme.primaryAccent : Color(.tertiaryLabel))
            }
            .padding(.vertical, 3)
        }
    }

    private func categoryIcon(_ symbol: String, hex: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(hex: hex).opacity(0.16))
                .frame(width: 38, height: 38)
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color(hex: hex))
        }
    }
}

// MARK: - Custom Category Editor

private struct CustomCategoryEditorView: View {
    @Environment(\.dismiss) private var dismiss

    let existing: WordCategory?
    let onSave: (WordCategory) -> Void

    @State private var name: String = ""
    @State private var symbol: String = "sparkles"
    @State private var accentHex: String = "6366F1"
    @State private var words: [WordEntry] = []
    @State private var newWord: String = ""
    @State private var newHint: String = ""

    private let symbolChoices = [
        "sparkles", "star.fill", "flame.fill", "music.note",
        "gamecontroller.fill", "car.fill", "globe.americas.fill", "bolt.fill"
    ]

    private let colorChoices = [
        "6366F1", "EF4444", "F97316", "10B981", "0EA5E9", "EC4899", "8B5CF6", "14B8A6"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Category Details") {
                    TextField("Category Name (e.g., Inside Jokes)", text: $name)
                        .textInputAutocapitalization(.words)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(symbolChoices, id: \.self) { sym in
                                Button {
                                    symbol = sym
                                    HapticManager.shared.selection()
                                } label: {
                                    Image(systemName: sym)
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(symbol == sym ? .white : Color(hex: accentHex))
                                        .frame(width: 38, height: 38)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(symbol == sym ? Color(hex: accentHex) : Color(hex: accentHex).opacity(0.14))
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(colorChoices, id: \.self) { hex in
                                Button {
                                    accentHex = hex
                                    HapticManager.shared.selection()
                                } label: {
                                    Circle()
                                        .fill(Color(hex: hex))
                                        .frame(width: 28, height: 28)
                                        .overlay {
                                            if accentHex == hex {
                                                Image(systemName: "checkmark")
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(.white)
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Add Words") {
                    TextField("Secret Word", text: $newWord)
                        .textInputAutocapitalization(.words)
                    TextField("Optional Imposter Hint", text: $newHint)

                    Button {
                        addWord()
                    } label: {
                        Label("Add Word to Deck", systemImage: "plus.circle.fill")
                            .fontWeight(.semibold)
                    }
                    .disabled(newWord.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Section("Words (\(words.count))") {
                    if words.isEmpty {
                        Text("Add at least 1 word to save this category.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(words) { entry in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.word)
                                    .font(.body.weight(.medium))
                                if !entry.imposterHint.isEmpty {
                                    Text("Hint: \(entry.imposterHint)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onDelete { offsets in
                            words.remove(atOffsets: offsets)
                        }
                    }
                }
            }
            .navigationTitle(existing == nil ? "New Category" : "Edit Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let category = WordCategory(
                            id: existing?.id ?? UUID(),
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            symbol: symbol,
                            accentHex: accentHex,
                            words: words,
                            isCustom: true
                        )
                        onSave(category)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || words.isEmpty)
                }
            }
            .onAppear {
                if let existing {
                    name = existing.name
                    symbol = existing.symbol
                    accentHex = existing.accentHex
                    words = existing.words
                }
            }
        }
    }

    private func addWord() {
        let trimmedWord = newWord.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedWord.isEmpty else { return }
        let trimmedHint = newHint.trimmingCharacters(in: .whitespacesAndNewlines)
        words.append(WordEntry(word: trimmedWord, imposterHint: trimmedHint))
        newWord = ""
        newHint = ""
        HapticManager.shared.tap()
    }
}
