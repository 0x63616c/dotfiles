import SwiftUI

struct RecentView: View {
    let switchboard: Switchboard

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle("Recent")
            VStack(alignment: .leading, spacing: 6) {
                ForEach(switchboard.recent) { link in
                    HStack {
                        Text(link.url.host() ?? link.url.absoluteString)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        Text(switchboard.profileName(link.profile))
                            .foregroundStyle(.secondary)
                    }
                    .font(.callout)
                }
            }
            .padding(12)
            .glassEffect(.regular, in: .rect(cornerRadius: 12))
        }
    }
}
