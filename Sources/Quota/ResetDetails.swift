import SwiftUI

struct ResetDetails: View {
    let segment: T3Segment
    let pool: T3Pool
    let credits: T3Credits?

    static func schedule(_ pool: T3Pool, account: String) -> [(String, Date)] {
        pool.windows.compactMap { window -> (String, Date)? in
            guard let member = window.segments.compactMap({ $0 }).first(where: { $0.key == account }),
                  let reset = T3Date.parse(member.reset) else { return nil }
            return (L.window(window.label), reset)
        }.sorted { $0.1 < $1.1 }
    }

    var body: some View {
        let schedule = Self.schedule(pool, account: segment.key)
        VStack(alignment: .leading, spacing: 10) {
            Text(segment.name).font(.quota(12, .medium)).lineLimit(1).truncationMode(.middle)
            if !schedule.isEmpty {
                Text(L.text("Upcoming resets")).foregroundStyle(.secondary)
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(schedule.indices, id: \.self) { index in
                            let row = schedule[index]
                            HStack {
                                Text(row.0).lineLimit(1).help(row.0)
                                Spacer()
                                Text(row.1.formatted(date: .abbreviated, time: .shortened)).monospacedDigit()
                                    .help(row.1.formatted(date: .complete, time: .standard))
                            }.frame(height: 18)
                        }
                    }
                }.frame(height: CGFloat(min(schedule.count, 6) * 24 - 6))
            }
            if let credits {
                Divider()
                HStack {
                    Image(systemName: "ticket")
                    Text(L.text("Banked resets"))
                    Spacer()
                    Text(String(credits.availableCount)).monospacedDigit()
                }
                if let expiry = T3Date.parse(credits.nextExpiresAt) {
                    Text(L.text("Next expires %@", expiry.formatted(date: .abbreviated, time: .shortened)))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .font(.quota(10)).foregroundStyle(Color(white: 0.88))
        .padding(14).frame(width: 298).background(Color.panel).preferredColorScheme(.dark)
    }
}
