import SwiftUI

struct ChangelogView: View {
    private enum Content {
        case loading, unavailable, empty
        case releases([ChangelogRelease])
    }

    @State private var content: Content = .loading

    var body: some View {
        Group {
            switch content {
            case .loading:
                ProgressView("Loading changelog")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .unavailable:
                ContentUnavailableView("Changelog unavailable", systemImage: "doc.text",
                                       description: Text("The release notes could not be opened."))
            case .empty:
                ContentUnavailableView("No release notes", systemImage: "list.bullet.rectangle",
                                       description: Text("Release history will appear here as it becomes available."))
            case .releases(let releases):
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(releases) { release in
                            ReleaseCard(release: release, expanded: release.id == releases.first?.id)
                        }
                    }
                    .frame(maxWidth: 680)
                    .padding(16)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .background(Theme.background)
        .navigationTitle("Changelog")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard case .loading = content else { return }
            let bundle = Bundle.main
            let localizedURL = bundle.preferredLocalizations.first == "fr"
                ? bundle.url(forResource: "CHANGELOG", withExtension: "md", subdirectory: nil, localization: "fr")
                : nil
            guard let url = localizedURL ?? bundle.url(forResource: "CHANGELOG", withExtension: "md"),
                  let markdown = try? String(contentsOf: url, encoding: .utf8) else {
                content = .unavailable
                return
            }
            let releases = ChangelogRelease.parse(markdown)
            content = releases.isEmpty ? .empty : .releases(releases)
        }
    }
}

private struct ReleaseCard: View {
    let release: ChangelogRelease
    @State private var expanded: Bool

    init(release: ChangelogRelease, expanded: Bool) {
        self.release = release
        _expanded = State(initialValue: expanded)
    }

    var body: some View {
        DisclosureGroup(isExpanded: $expanded) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(release.blocks.enumerated()), id: \.offset) { _, block in
                    blockView(block)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 14)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text("Solta5 \(release.version)")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                if let date = release.date {
                    Text(date)
                        .font(.caption)
                        .foregroundStyle(Theme.dim)
                }
            }
        }
        .card()
    }

    @ViewBuilder
    private func blockView(_ block: ChangelogRelease.Block) -> some View {
        let text = Text((try? AttributedString(markdown: block.text,
                                               options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
                        ?? AttributedString(block.text))
        switch block.kind {
        case .heading:
            text
                .font(.subheadline.bold())
                .accessibilityAddTraits(.isHeader)
        case .paragraph:
            text.font(.subheadline)
        case .bullet(let indented):
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text("•")
                    .foregroundStyle(Theme.dim)
                    .accessibilityHidden(true)
                text
            }
            .font(.subheadline)
            .padding(.leading, indented ? 18 : 0)
        }
    }
}
