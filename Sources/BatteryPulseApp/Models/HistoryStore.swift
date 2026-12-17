import Foundation

final class HistoryStore: ObservableObject {
    @Published private(set) var samples: [BatterySample] = []

    private let fileURL: URL?

    init() {
        if let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            let dir = appSupport.appendingPathComponent("BatteryPulse", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.fileURL = dir.appendingPathComponent("history.json")
        } else {
            self.fileURL = nil
        }
        load()
    }

    func append(_ sample: BatterySample, retentionHours: Int) {
        samples.append(sample)
        prune(retentionHours: retentionHours)
        save()
    }

    func clear() {
        samples.removeAll()
        if let url = fileURL {
            try? FileManager.default.removeItem(at: url)
        }
    }

    private func prune(retentionHours: Int) {
        let cutoff = Date().addingTimeInterval(-Double(max(1, retentionHours)) * 3600)
        samples.removeAll { $0.timestamp < cutoff }
        if samples.count > 2000 {
            samples.removeFirst(samples.count - 2000)
        }
    }

    private func load() {
        guard let url = fileURL,
              let data = try? Data(contentsOf: url) else {
            return
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([BatterySample].self, from: data) {
            self.samples = decoded
        }
    }

    private func save() {
        guard let url = fileURL else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(samples) {
            try? data.write(to: url, options: .atomic)
        }
    }
}
