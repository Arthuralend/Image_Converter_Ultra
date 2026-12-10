import Foundation
import SwiftUI

struct Item: Identifiable {
    enum Status {
        case waiting, working
        case done(before: Int, after: Int)
        case skipped(String)
        case failed(String)
    }
    let id = UUID()
    let url: URL
    var status: Status = .waiting
    var progress: Double? = nil
    var isVideo: Bool { MediaKind(url: url) == .video }
}

@MainActor
final class Processor: ObservableObject {
    static let shared = Processor()
    @Published var items: [Item] = []
    @Published var savedBytes = 0

    var busy: Bool {
        items.contains { if case .waiting = $0.status { return true }; if case .working = $0.status { return true }; return false }
    }

    func add(_ urls: [URL]) {
        Task {
            let files = await Task.detached { Compressor.collect(urls) }.value
            guard !files.isEmpty else { return }
            let new = files.map { Item(url: $0) }
            items.insert(contentsOf: new, at: 0)
            await run(new)
        }
    }

    private func run(_ batch: [Item]) async {
        // Videos are encoded one at a time (hardware encoder), photos in parallel.
        let videos = batch.filter { $0.isVideo }
        let photos = batch.filter { !$0.isVideo }
        async let v: Void = runVideos(videos)
        await runPhotos(photos)
        await v
    }

    private func runVideos(_ videos: [Item]) async {
        for item in videos { await handle(item) }
    }

    private func runPhotos(_ photos: [Item]) async {
        let limit = max(2, ProcessInfo.processInfo.activeProcessorCount)
        await withTaskGroup(of: Void.self) { group in
            var it = photos.makeIterator()
            for _ in 0..<limit {
                guard let item = it.next() else { break }
                group.addTask { await self.handle(item) }
            }
            while await group.next() != nil {
                if let item = it.next() { group.addTask { await self.handle(item) } }
            }
        }
    }

    private func handle(_ item: Item) async {
        set(item.id, .working)
        do {
            let id = item.id
            let outcome = try await Compressor.process(item.url) { p in
                Task { @MainActor in Processor.shared.setProgress(id, p) }
            }
            switch outcome {
            case let .compressed(b, a):
                savedBytes += b - a
                set(item.id, .done(before: b, after: a))
            case let .skipped(why):
                set(item.id, .skipped(why))
            }
        } catch {
            set(item.id, .failed(error.localizedDescription))
        }
    }

    private func set(_ id: UUID, _ s: Item.Status) {
        if let i = items.firstIndex(where: { $0.id == id }) {
            items[i].status = s
            if case .working = s {} else { items[i].progress = nil }
        }
    }

    func setProgress(_ id: UUID, _ p: Double) {
        if let i = items.firstIndex(where: { $0.id == id }), case .working = items[i].status {
            items[i].progress = p
        }
    }

    func clear() { items.removeAll { if case .working = $0.status { return false }; if case .waiting = $0.status { return false }; return true } }
}
