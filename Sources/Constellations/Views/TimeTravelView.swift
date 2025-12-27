import SwiftUI

/// Time Travel - View vault evolution over time
struct TimeTravelView: View {
    @ObservedObject var vault: Vault
    @State private var selectedDate: Date = Date()
    @State private var timelineNotes: [Note] = []
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.95)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                // Header
                HStack {
                    Text("Time Travel")
                        .font(.largeTitle)
                        .fontWeight(.light)

                    Spacer()

                    Button("Done") {
                        onDismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()

                // Timeline slider
                VStack(spacing: 8) {
                    Text("Vault State: \(selectedDate.formatted(date: .long, time: .omitted))")
                        .font(.title2)

                    if let earliestDate = vault.notes.map({ $0.createdDate }).min() {
                        TimelineSlider(
                            value: $selectedDate,
                            range: earliestDate...Date()
                        )
                        .onChange(of: selectedDate) { newDate in
                            updateTimeline(for: newDate)
                        }
                    }

                    HStack {
                        if let earliestDate = vault.notes.map({ $0.createdDate }).min() {
                            Text(earliestDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Text("Today")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(.ultraThinMaterial)
                .cornerRadius(12)
                .padding(.horizontal)

                // Stats
                HStack(spacing: 40) {
                    StatCard(
                        title: "Notes Created",
                        value: "\(timelineNotes.count)",
                        icon: "doc.text"
                    )

                    StatCard(
                        title: "Total Links",
                        value: "\(calculateTotalLinks())",
                        icon: "link"
                    )

                    StatCard(
                        title: "Tags Used",
                        value: "\(calculateTotalTags())",
                        icon: "tag"
                    )
                }
                .padding()

                // Temporal clusters
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Notes Created Near This Time")
                            .font(.headline)
                            .padding(.horizontal)

                        LazyVStack(spacing: 8) {
                            ForEach(getNearbyNotes(), id: \.id) { note in
                                TimelineNoteRow(note: note)
                            }
                        }
                    }
                }

                Spacer()
            }
        }
        .onAppear {
            selectedDate = Date()
            updateTimeline(for: selectedDate)
        }
    }

    private func updateTimeline(for date: Date) {
        timelineNotes = vault.notes.filter { $0.createdDate <= date }
    }

    private func calculateTotalLinks() -> Int {
        var linkCount = 0
        for note in timelineNotes {
            linkCount += note.outgoingLinks.filter { linkedTitle in
                timelineNotes.contains { $0.title == linkedTitle }
            }.count
        }
        return linkCount
    }

    private func calculateTotalTags() -> Int {
        Set(timelineNotes.flatMap { $0.allTags }).count
    }

    private func getNearbyNotes() -> [Note] {
        let calendar = Calendar.current
        let weekRange: TimeInterval = 7 * 24 * 60 * 60 // 7 days

        return timelineNotes.filter { note in
            abs(note.createdDate.timeIntervalSince(selectedDate)) <= weekRange
        }
        .sorted { $0.createdDate > $1.createdDate }
    }
}

/// Custom timeline slider
struct TimelineSlider: View {
    @Binding var value: Date
    let range: ClosedRange<Date>

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Track
                Rectangle()
                    .fill(Color.white.opacity(0.2))
                    .frame(height: 4)

                // Filled track
                Rectangle()
                    .fill(Color.blue)
                    .frame(width: sliderPosition(in: geometry.size.width), height: 4)

                // Thumb
                Circle()
                    .fill(Color.blue)
                    .frame(width: 20, height: 20)
                    .offset(x: sliderPosition(in: geometry.size.width) - 10)
                    .gesture(
                        DragGesture()
                            .onChanged { gesture in
                                updateValue(from: gesture.location.x, width: geometry.size.width)
                            }
                    )
            }
        }
        .frame(height: 20)
    }

    private func sliderPosition(in width: CGFloat) -> CGFloat {
        let totalRange = range.upperBound.timeIntervalSince(range.lowerBound)
        let currentOffset = value.timeIntervalSince(range.lowerBound)
        let percentage = currentOffset / totalRange
        return width * percentage
    }

    private func updateValue(from xPosition: CGFloat, width: CGFloat) {
        let percentage = max(0, min(1, xPosition / width))
        let totalRange = range.upperBound.timeIntervalSince(range.lowerBound)
        let newDate = range.lowerBound.addingTimeInterval(totalRange * percentage)
        value = newDate
    }
}

/// Stat card for time travel view
struct StatCard: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundColor(.blue)

            Text(value)
                .font(.system(size: 36, weight: .bold))

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(12)
    }
}

/// Row showing a note in the timeline
struct TimelineNoteRow: View {
    let note: Note

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(note.title)
                    .font(.headline)

                Text(note.createdDate.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            HStack(spacing: 16) {
                Label("\(note.totalConnections)", systemImage: "link")
                    .font(.caption)
                    .foregroundColor(.secondary)

                if !note.allTags.isEmpty {
                    Label("\(note.allTags.count)", systemImage: "tag")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(8)
        .padding(.horizontal)
    }
}
