import SwiftUI

@main
struct FieldNotesApp: App {
    var body: some Scene {
        WindowGroup {
            JournalView()
        }
    }
}

private let paper = Color(red: 0.97, green: 0.96, blue: 0.92)
private let ink = Color(red: 0.14, green: 0.22, blue: 0.19)

private enum Entry: String, CaseIterable, Identifiable {
    case lake, hills, forest, peaks, morning

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lake: "A quiet lake"
        case .hills: "Out past the hills"
        case .forest: "At the edge of the woods"
        case .peaks: "The high path"
        case .morning: "Before the town woke"
        }
    }

    var date: String {
        switch self {
        case .lake: "08 JUN 2026"
        case .hills: "22 MAY 2026"
        case .forest: "18 APR 2026"
        case .peaks: "10 APR 2026"
        case .morning: "03 APR 2026"
        }
    }

    var note: String {
        switch self {
        case .lake: "We paused at the water and watched the light change."
        case .hills: "A short walk became an afternoon outside."
        case .forest: "We stood still for a moment before carrying on."
        case .peaks: "Clouds passed over the ridge while we took a break."
        case .morning: "The fields were still quiet at first light."
        }
    }
}

private struct JournalView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var photos
    @State private var path: [Entry] = []

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Field Notes")
                        .font(.system(.largeTitle, design: .serif))
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("journal-title")
                    ForEach(Entry.allCases) { entry in
                        Button {
                            if path.isEmpty {
                                path.append(entry)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 0) {
                                photoSource(entry)
                                EntryLabel(entry: entry, detail: false)
                                    .padding(12)
                            }
                            .background(.white, in: .rect(cornerRadius: 20))
                            .clipShape(.rect(cornerRadius: 20))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(entry.title)
                        .accessibilityIdentifier("open-\(entry.id)")
                    }
                }
                .padding(24)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .background(paper)
            .foregroundStyle(ink)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationDestination(for: Entry.self) { entry in
                if reduceMotion {
                    detail(entry)
                } else {
                    detail(entry)
                        .navigationTransition(.zoom(sourceID: entry.id, in: photos))
                }
            }
        }
        .tint(ink)
        .preferredColorScheme(.light)
    }

    @ViewBuilder
    private func photoSource(_ entry: Entry) -> some View {
        let photo = EntryPhoto(entry: entry, ratio: 2.9)
        if reduceMotion {
            photo
        } else {
            photo.matchedTransitionSource(id: entry.id, in: photos)
        }
    }

    private func detail(_ entry: Entry) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                EntryPhoto(entry: entry, ratio: 1.12)
                    .clipShape(.rect(cornerRadius: 20))
                EntryLabel(entry: entry, detail: true)
                Text(entry.note)
            }
            .padding(24)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("detail-\(entry.id)")
        .foregroundStyle(ink)
        .background(paper)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.visible, for: .navigationBar)
    }
}

private struct EntryPhoto: View {
    let entry: Entry
    let ratio: CGFloat

    var body: some View {
        Color.clear
            .aspectRatio(ratio, contentMode: .fit)
            .overlay {
                Image("\(entry.id).jpg")
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

private struct EntryLabel: View {
    let entry: Entry
    let detail: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(entry.date)
                .font(.caption.weight(.semibold))
                .tracking(1.3)
            Text(entry.title)
                .font(.system(detail ? .largeTitle : .title2, design: .serif))
                .accessibilityAddTraits(detail ? .isHeader : [])
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(ink)
    }
}
