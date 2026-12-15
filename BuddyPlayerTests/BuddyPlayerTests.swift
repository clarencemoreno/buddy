import Foundation
import AVFoundation
import XCTest

// MARK: - Test Models (logic preserved from the original @main runner)

struct TestVoiceCommandParser {
    static func normalize(_ phrase: String) -> String {
        phrase.lowercased()
            .replacingOccurrences(of: "[^a-z0-9 ]", with: "", options: .regularExpression)
            .split(whereSeparator: { $0 == " " })
            .joined(separator: " ")
    }

    static func isNextVideo(_ phrase: String) -> Bool {
        let normalized = normalize(phrase)
        guard !normalized.isEmpty else { return false }
        if normalized == "next video" || normalized == "next" {
            return true
        }
        let words = normalized.split(separator: " ")
        if words.count >= 2 {
            let tail2 = words.suffix(2).joined(separator: " ")
            if tail2 == "next video" { return true }
        }
        if words.last == "next" {
            return true
        }
        return normalized.hasSuffix("next video") || normalized.contains("next video")
    }

    static func isFastForward(_ phrase: String) -> Bool {
        let normalized = normalize(phrase)
        guard !normalized.isEmpty else { return false }
        let exactMatches = [
            "fast forward",
            "forward",
            "skip forward",
            "fast forward 30 seconds",
            "fast forward 30 sec",
            "skip 30 seconds"
        ]
        if exactMatches.contains(normalized) || normalized.hasPrefix("fast forward") || normalized.hasPrefix("skip forward") {
            return true
        }
        let words = normalized.split(separator: " ")
        if words.count >= 2 {
            let tail2 = words.suffix(2).joined(separator: " ")
            if tail2 == "fast forward" || tail2 == "skip forward" { return true }
        }
        if words.last == "forward" {
            return true
        }
        return normalized.contains("fast forward") || normalized.contains("skip forward")
    }
}

struct TestVideoItem: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let youtubeID: String?
    let color: String
    let symbol: String
    let localVideo: String?
    let category: String?
    let daveAvaCategory: String?

    init(id: String, title: String, youtubeID: String? = nil, color: String, symbol: String,
         localVideo: String? = nil, category: String? = nil, daveAvaCategory: String? = nil) {
        self.id = id
        self.title = title
        self.youtubeID = youtubeID
        self.color = color
        self.symbol = symbol
        self.localVideo = localVideo
        self.category = category
        self.daveAvaCategory = daveAvaCategory
    }
}

enum TestMediaResolver {
    static var mockBundleResources: [String: URL] = [:]

    static func localURL(for item: TestVideoItem) -> URL? {
        guard let filename = item.localVideo, !filename.isEmpty else { return nil }
        if let mock = mockBundleResources[filename] {
            return mock
        }
        let fileExtension = (filename as NSString).pathExtension
        let baseName = (filename as NSString).deletingPathExtension
        if !fileExtension.isEmpty, let url = Bundle.main.url(forResource: baseName, withExtension: fileExtension) {
            return url
        }
        if let url = Bundle.main.url(forResource: filename, withExtension: nil) {
            return url
        }
        return nil
    }

    static func hasLocalMedia(for item: TestVideoItem) -> Bool {
        return localURL(for: item) != nil
    }
}

@MainActor
final class TestNarrationController {
    static let shared = TestNarrationController()
    private(set) var isPlaying = false
    private(set) var playingVideoID: String?
    private(set) var playCallCount = 0
    private(set) var sessionStartCount = 0

    func play(for videoID: String) {
        guard videoID == "dWMERmTv5z0" || videoID == "ant_grasshopper" else { return }
        playCallCount += 1
        // Idempotent ready callback guard
        guard playingVideoID != videoID || !isPlaying else { return }
        stop()
        isPlaying = true
        playingVideoID = videoID
        sessionStartCount += 1
    }

    func stop() {
        isPlaying = false
        playingVideoID = nil
    }
}

@MainActor
final class TestPlayerModel {
    var index = 0
    var isPlaying = true
    var isTransitioning = false
    var isChanging = false
    var isLoading = false
    var offlineMode = false {
        didSet {
            handleOfflineModeChange()
        }
    }
    var playlist: [TestVideoItem]

    var offlinePlaylist: [TestVideoItem] {
        playlist.filter { TestMediaResolver.hasLocalMedia(for: $0) }
    }

    var activePlaylist: [TestVideoItem] {
        offlineMode ? offlinePlaylist : playlist
    }

    var current: TestVideoItem? {
        guard !activePlaylist.isEmpty else { return nil }
        if index >= 0 && index < activePlaylist.count {
            return activePlaylist[index]
        }
        return activePlaylist.first
    }

    var fastForwardInterval: Double = 30.0 {
        didSet {
            if fastForwardInterval <= 0 { fastForwardInterval = 30.0 }
        }
    }
    var lastFastForwardSeekTime: Double?

    init(playlist: [TestVideoItem], fastForwardInterval: Double = 30.0) {
        self.playlist = playlist
        self.fastForwardInterval = fastForwardInterval > 0 ? fastForwardInterval : 30.0
    }

    private func handleOfflineModeChange() {
        TestNarrationController.shared.stop()
        let items = activePlaylist
        if items.isEmpty {
            index = 0
            isLoading = false
            return
        }
        if index >= items.count {
            index = 0
        }
    }

    func next(source: String = "swipe") {
        let items = activePlaylist
        guard !items.isEmpty else { return }
        TestNarrationController.shared.stop()
        index = (index + 1) % items.count
        isPlaying = true
    }

    func fastForward(seconds: Double? = nil, currentTime: Double, duration: Double?) -> Double? {
        let interval = seconds ?? fastForwardInterval
        guard interval > 0, current != nil, !isChanging, !isTransitioning, !currentTime.isNaN else {
            return nil
        }
        let targetSeconds: Double
        if let duration = duration, duration.isFinite, !duration.isNaN, duration > 0 {
            targetSeconds = min(currentTime + interval, duration)
        } else {
            targetSeconds = currentTime + interval
        }
        let clamped = max(0, targetSeconds)
        lastFastForwardSeekTime = clamped
        return clamped
    }

    func selectVideo(item: TestVideoItem, source: String = "caregiver") {
        if offlineMode {
            guard TestMediaResolver.hasLocalMedia(for: item) else { return }
            guard let targetIndex = offlinePlaylist.firstIndex(where: { $0.id == item.id }) else { return }
            selectVideo(at: targetIndex, source: source)
        } else {
            guard let targetIndex = playlist.firstIndex(where: { $0.id == item.id }) else { return }
            selectVideo(at: targetIndex, source: source)
        }
    }

    func selectVideo(at index: Int, source: String = "caregiver") {
        let items = activePlaylist
        guard index >= 0 && index < items.count else { return }
        TestNarrationController.shared.stop()
        self.index = index
        self.isPlaying = true
    }
}

// MARK: - XCTest Suites

@MainActor
final class SchemaTests: XCTestCase {
    func testDaveAndAvaPlaylistSchema() throws {
        guard let url = Bundle.main.url(forResource: "playlist", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let playlist = try? JSONDecoder().decode([TestVideoItem].self, from: data)
        else {
            XCTFail("Could not load bundled playlist.json")
            return
        }

        let daveAndAva = playlist.filter { $0.category == "Dave and Ava" }
        XCTAssertEqual(daveAndAva.count, 20)
        XCTAssertEqual(Set(daveAndAva.map(\.id)).count, 20)
        XCTAssertTrue(daveAndAva.allSatisfy { $0.localVideo?.isEmpty == false })
        XCTAssertTrue(daveAndAva.allSatisfy { $0.daveAvaCategory?.isEmpty == false })
    }

    func testSchemaBackwardsCompatibility() {
        // Test Suite 1: VideoItem Schema Backwards Compatibility
        let legacyJSON = """
        [
            {"id": "vid1", "title": "Legacy 1", "youtubeID": "abc", "color": "FF0000", "symbol": "play.fill"},
            {"id": "vid2", "title": "Legacy 2", "youtubeID": "def", "color": "00FF00", "symbol": "pause.fill"}
        ]
        """.data(using: .utf8)!

        let decodedLegacy = try? JSONDecoder().decode([TestVideoItem].self, from: legacyJSON)
        XCTAssertNotNil(decodedLegacy, "Decodes legacy playlist JSON without localVideo field")
        XCTAssertEqual(decodedLegacy?.count, 2, "Legacy count matches 2")
        XCTAssertEqual(decodedLegacy?[0].localVideo, nil, "Legacy item localVideo is nil")

        let newJSON = """
        [
            {"id": "local1", "title": "Offline Video", "youtubeID": null, "color": "5DBB63", "symbol": "ant.circle.fill", "localVideo": "ant_grasshopper.mp4"}
        ]
        """.data(using: .utf8)!

        let decodedNew = try? JSONDecoder().decode([TestVideoItem].self, from: newJSON)
        XCTAssertNotNil(decodedNew, "Decodes new schema with localVideo field")
        XCTAssertEqual(decodedNew?[0].localVideo, "ant_grasshopper.mp4", "New item localVideo decodes string accurately")
    }
}

@MainActor
final class MediaResolverTests: XCTestCase {
    func testMediaResolverResolution() {
        // Test Suite 2: MediaResolver Resolution
        let dummyURL = URL(fileURLWithPath: "/tmp/ant_grasshopper.mp4")
        TestMediaResolver.mockBundleResources["ant_grasshopper.mp4"] = dummyURL

        let localItem = TestVideoItem(id: "ant_grasshopper", title: "Ant", color: "FFF", symbol: "star", localVideo: "ant_grasshopper.mp4")
        let remoteItem = TestVideoItem(id: "yt1", title: "Remote", youtubeID: "abc123", color: "000", symbol: "wifi", localVideo: nil)
        let missingItem = TestVideoItem(id: "missing", title: "Missing", color: "111", symbol: "x", localVideo: "not_found.mp4")

        XCTAssertTrue(TestMediaResolver.hasLocalMedia(for: localItem), "MediaResolver finds bundled local item")
        XCTAssertEqual(TestMediaResolver.localURL(for: localItem), dummyURL, "MediaResolver returns correct URL for bundled local item")
        XCTAssertFalse(TestMediaResolver.hasLocalMedia(for: remoteItem), "MediaResolver returns false for remote-only item")
        XCTAssertNil(TestMediaResolver.localURL(for: remoteItem), "MediaResolver returns nil URL for remote-only item")
        XCTAssertFalse(TestMediaResolver.hasLocalMedia(for: missingItem), "MediaResolver returns false for missing file")
    }
}

@MainActor
final class NarrationLifecycleTests: XCTestCase {
    func testNarrationLifecycleAndIdempotency() {
        // Test Suite 3: Narration Lifecycle & Idempotent Ready Callbacks
        let narration = TestNarrationController.shared
        narration.stop()

        XCTAssertFalse(narration.isPlaying, "Narration initially not playing")
        narration.play(for: "ant_grasshopper")
        XCTAssertTrue(narration.isPlaying, "Narration playing after play(for: ant_grasshopper)")
        XCTAssertEqual(narration.playingVideoID, "ant_grasshopper", "PlayingVideoID matches ant_grasshopper")
        XCTAssertEqual(narration.playCallCount, 1, "Play call count is 1")
        XCTAssertEqual(narration.sessionStartCount, 1, "Audio session start count is 1")

        // Call play() again with the SAME video ID (idempotent ready callback simulation)
        narration.play(for: "ant_grasshopper")
        XCTAssertEqual(narration.playCallCount, 2, "Second onReady callback registered")
        XCTAssertEqual(narration.sessionStartCount, 1, "Session did not restart (idempotent callback honored)")
        XCTAssertTrue(narration.isPlaying, "Narration remains uninterruptedly playing")

        // Calling play() for unsupported video does not play
        narration.play(for: "unsupported_video")
        XCTAssertTrue(narration.isPlaying, "Unrelated video play does not mutate current narration")
        XCTAssertEqual(narration.playingVideoID, "ant_grasshopper", "PlayingVideoID still ant_grasshopper")

        // Stop clears state
        narration.stop()
        XCTAssertFalse(narration.isPlaying, "Narration stopped after stop()")
        XCTAssertNil(narration.playingVideoID, "PlayingVideoID nil after stop()")
    }
}

@MainActor
final class NarrationStopTests: XCTestCase {
    func testNarrationStopOnNextAndSelection() {
        // Test Suite 4: Narration Stop On Next and Stop On Selection
        let item1 = TestVideoItem(id: "ant_grasshopper", title: "Ant", color: "111", symbol: "s1", localVideo: "ant_grasshopper.mp4")
        let item2 = TestVideoItem(id: "dWMERmTv5z0", title: "Dinos", youtubeID: "dWMERmTv5z0", color: "222", symbol: "s2")
        let item3 = TestVideoItem(id: "vid3", title: "Song 3", youtubeID: "vid3", color: "333", symbol: "s3")

        let model = TestPlayerModel(playlist: [item1, item2, item3])

        // Scenario A: Tap/Swipe Next stops narration
        let narration = TestNarrationController.shared
        narration.stop()
        narration.play(for: "ant_grasshopper")
        XCTAssertTrue(narration.isPlaying, "Narration started for test 4A")
        model.next(source: "touch")
        XCTAssertFalse(narration.isPlaying, "Narration stopped on model.next(source: touch)")
        XCTAssertNil(narration.playingVideoID, "Narration video ID cleared on next")

        // Scenario B: Caregiver Select Video stops narration
        narration.play(for: "ant_grasshopper")
        XCTAssertTrue(narration.isPlaying, "Narration started for test 4B")
        model.selectVideo(item: item3, source: "caregiver")
        XCTAssertFalse(narration.isPlaying, "Narration stopped on caregiver selection")
        XCTAssertNil(narration.playingVideoID, "Narration video ID cleared on selection")
    }
}

@MainActor
final class OfflineModeTests: XCTestCase {
    func testOfflineModePlaylistsAndCyclicWrapping() {
        // Test Suite 5: Offline Mode Playlists & Cyclic Wrapping
        let localItemA = TestVideoItem(id: "locA", title: "Local A", color: "A", symbol: "1", localVideo: "locA.mp4")
        let localItemB = TestVideoItem(id: "locB", title: "Local B", color: "B", symbol: "2", localVideo: "locB.mp4")
        let localItemC = TestVideoItem(id: "locC", title: "Local C", color: "C", symbol: "3", localVideo: "locC.mp4")
        let remoteItemX = TestVideoItem(id: "remX", title: "Remote X", youtubeID: "remX", color: "X", symbol: "4")
        let remoteItemY = TestVideoItem(id: "remY", title: "Remote Y", youtubeID: "remY", color: "Y", symbol: "5")

        TestMediaResolver.mockBundleResources["locA.mp4"] = URL(fileURLWithPath: "/tmp/locA.mp4")
        TestMediaResolver.mockBundleResources["locB.mp4"] = URL(fileURLWithPath: "/tmp/locB.mp4")
        TestMediaResolver.mockBundleResources["locC.mp4"] = URL(fileURLWithPath: "/tmp/locC.mp4")

        let multiModel = TestPlayerModel(playlist: [localItemA, remoteItemX, localItemB, remoteItemY, localItemC])

        // In Online mode:
        XCTAssertEqual(multiModel.activePlaylist.count, 5, "Online mode activePlaylist contains all 5 items")
        XCTAssertEqual(multiModel.activePlaylist.map(\.id), ["locA", "remX", "locB", "remY", "locC"], "Source playlist order preserved")

        // Switch to Offline mode:
        multiModel.offlineMode = true
        XCTAssertEqual(multiModel.activePlaylist.count, 3, "Offline mode activePlaylist contains exactly 3 local items")
        XCTAssertEqual(multiModel.activePlaylist.map(\.id), ["locA", "locB", "locC"], "Offline playlist derives local subset in source order")

        // Cyclic navigation in offline mode:
        XCTAssertEqual(multiModel.current?.id, "locA", "Initial offline video is locA (index 0)")
        multiModel.next()
        XCTAssertEqual(multiModel.current?.id, "locB", "Advancing from locA goes to locB (index 1)")
        multiModel.next()
        XCTAssertEqual(multiModel.current?.id, "locC", "Advancing from locB goes to locC (index 2)")
        multiModel.next()
        XCTAssertEqual(multiModel.current?.id, "locA", "Advancing from last item locC wraps back to locA (index 0)")

        // Switch back to Online mode:
        multiModel.offlineMode = false
        XCTAssertEqual(multiModel.activePlaylist.count, 5, "Online mode restored with 5 items")
    }
}

@MainActor
final class CaregiverSelectionTests: XCTestCase {
    func testCaregiverRejectsRemoteSelectionOffline() {
        // Test Suite 6: Caregiver Disallows Remote Selection Offline
        let localItemA = TestVideoItem(id: "locA", title: "Local A", color: "A", symbol: "1", localVideo: "locA.mp4")
        let localItemC = TestVideoItem(id: "locC", title: "Local C", color: "C", symbol: "3", localVideo: "locC.mp4")
        let remoteItemX = TestVideoItem(id: "remX", title: "Remote X", youtubeID: "remX", color: "X", symbol: "4")

        TestMediaResolver.mockBundleResources["locA.mp4"] = URL(fileURLWithPath: "/tmp/locA.mp4")
        TestMediaResolver.mockBundleResources["locC.mp4"] = URL(fileURLWithPath: "/tmp/locC.mp4")

        let multiModel = TestPlayerModel(playlist: [localItemA, remoteItemX, localItemC])
        multiModel.offlineMode = true

        multiModel.selectVideo(item: remoteItemX)
        XCTAssertEqual(multiModel.current?.id, "locA", "Selecting remote video in offline mode is rejected; current remains locA")

        multiModel.selectVideo(item: localItemC)
        XCTAssertEqual(multiModel.current?.id, "locC", "Selecting local video in offline mode succeeds; current becomes locC")
    }
}

@MainActor
final class EmptyStateTests: XCTestCase {
    func testCalmEmptyStateOffline() {
        // Test Suite 7: Calm Empty State When No Local Media Exists Offline
        let remoteItemX = TestVideoItem(id: "remX", title: "Remote X", youtubeID: "remX", color: "X", symbol: "4")
        let remoteItemY = TestVideoItem(id: "remY", title: "Remote Y", youtubeID: "remY", color: "Y", symbol: "5")

        let emptyLocalModel = TestPlayerModel(playlist: [remoteItemX, remoteItemY])
        emptyLocalModel.offlineMode = true
        XCTAssertTrue(emptyLocalModel.offlinePlaylist.isEmpty, "offlinePlaylist is empty when no local media exists")
        XCTAssertTrue(emptyLocalModel.activePlaylist.isEmpty, "activePlaylist is empty")
        XCTAssertNil(emptyLocalModel.current, "current returns nil safely without crash")
        emptyLocalModel.next()
        XCTAssertEqual(emptyLocalModel.index, 0, "next() on empty offline playlist safely no-ops")
    }
}

@MainActor
final class PlaybackTerminalEventTests: XCTestCase {
    func testDuplicateTerminalEventsAdvanceOnlyOnce() {
        let first = TestVideoItem(id: "first", title: "First", color: "1", symbol: "1", localVideo: "first.mp4")
        let second = TestVideoItem(id: "second", title: "Second", color: "2", symbol: "2", localVideo: "second.mp4")
        TestMediaResolver.mockBundleResources["first.mp4"] = URL(fileURLWithPath: "/tmp/first.mp4")
        TestMediaResolver.mockBundleResources["second.mp4"] = URL(fileURLWithPath: "/tmp/second.mp4")
        let model = TestPlayerModel(playlist: [first, second])

        var handledVideoID: String?
        func terminal(_ videoID: String) {
            guard model.current?.id == videoID, handledVideoID != videoID else { return }
            handledVideoID = videoID
            model.next(source: "ended")
        }

        terminal("first")
        terminal("first")
        XCTAssertEqual(model.current?.id, "second")
    }

    func testLateTerminalEventFromOldVideoIsIgnored() {
        let first = TestVideoItem(id: "first", title: "First", color: "1", symbol: "1", localVideo: "first.mp4")
        let second = TestVideoItem(id: "second", title: "Second", color: "2", symbol: "2", localVideo: "second.mp4")
        TestMediaResolver.mockBundleResources["first.mp4"] = URL(fileURLWithPath: "/tmp/first.mp4")
        TestMediaResolver.mockBundleResources["second.mp4"] = URL(fileURLWithPath: "/tmp/second.mp4")
        let model = TestPlayerModel(playlist: [first, second])

        model.next(source: "touch")
        let currentAfterTouch = model.current?.id
        if model.current?.id == "first" { model.next(source: "ended") }
        XCTAssertEqual(model.current?.id, currentAfterTouch)
    }
}

@MainActor
final class OfflineModeTransitionTests: XCTestCase {
    func testRapidOfflineModeTogglesLeaveSafeQueueState() {
        let local = TestVideoItem(id: "local", title: "Local", color: "1", symbol: "1", localVideo: "local.mp4")
        let remote = TestVideoItem(id: "remote", title: "Remote", youtubeID: "remote", color: "2", symbol: "2")
        TestMediaResolver.mockBundleResources["local.mp4"] = URL(fileURLWithPath: "/tmp/local.mp4")
        let model = TestPlayerModel(playlist: [local, remote])

        for _ in 0..<100 {
            model.offlineMode = true
            XCTAssertEqual(model.activePlaylist.map(\.id), ["local"])
            XCTAssertEqual(model.current?.id, "local")
            model.offlineMode = false
            XCTAssertEqual(model.activePlaylist.map(\.id), ["local", "remote"])
            XCTAssertNotNil(model.current)
        }

        model.offlineMode = true
        model.next()
        XCTAssertEqual(model.current?.id, "local")
        XCTAssertEqual(model.index, 0)
    }

    func testRapidTogglesWithEmptyOfflineLibraryRemainNoOp() {
        let remote = TestVideoItem(id: "remote", title: "Remote", youtubeID: "remote", color: "2", symbol: "2")
        let model = TestPlayerModel(playlist: [remote])

        for _ in 0..<100 {
            model.offlineMode = true
            XCTAssertTrue(model.activePlaylist.isEmpty)
            XCTAssertNil(model.current)
            model.next()
            model.offlineMode = false
            XCTAssertEqual(model.current?.id, "remote")
        }
    }
}

// MARK: - Voice Command & Fast Forward Test Suites

@MainActor
final class VoiceCommandParserTests: XCTestCase {
    func testNextVideoRecognition() {
        XCTAssertTrue(TestVoiceCommandParser.isNextVideo("next video"))
        XCTAssertTrue(TestVoiceCommandParser.isNextVideo("Next Video"))
        XCTAssertTrue(TestVoiceCommandParser.isNextVideo("  next video!  "))
        XCTAssertTrue(TestVoiceCommandParser.isNextVideo("next"))
        XCTAssertTrue(TestVoiceCommandParser.isNextVideo("can you play the next video"))
        XCTAssertTrue(TestVoiceCommandParser.isNextVideo("okay buddy next video"))
        XCTAssertFalse(TestVoiceCommandParser.isNextVideo("play next song"))
        XCTAssertFalse(TestVoiceCommandParser.isNextVideo("fast forward"))
        XCTAssertFalse(TestVoiceCommandParser.isNextVideo(""))
    }

    func testFastForwardRecognition() {
        XCTAssertTrue(TestVoiceCommandParser.isFastForward("fast forward"))
        XCTAssertTrue(TestVoiceCommandParser.isFastForward("Fast Forward!"))
        XCTAssertTrue(TestVoiceCommandParser.isFastForward("forward"))
        XCTAssertTrue(TestVoiceCommandParser.isFastForward("skip forward"))
        XCTAssertTrue(TestVoiceCommandParser.isFastForward("fast forward 30 seconds"))
        XCTAssertTrue(TestVoiceCommandParser.isFastForward("fast forward 30 sec"))
        XCTAssertTrue(TestVoiceCommandParser.isFastForward("skip 30 seconds"))
        XCTAssertTrue(TestVoiceCommandParser.isFastForward("can you fast forward"))
        XCTAssertTrue(TestVoiceCommandParser.isFastForward("please skip forward"))
        XCTAssertTrue(TestVoiceCommandParser.isFastForward("um fast forward"))
        XCTAssertFalse(TestVoiceCommandParser.isFastForward("rewind"))
        XCTAssertFalse(TestVoiceCommandParser.isFastForward("next video"))
        XCTAssertFalse(TestVoiceCommandParser.isFastForward("stop"))
        XCTAssertFalse(TestVoiceCommandParser.isFastForward(""))
    }

    func testVoiceCommandCooldownEnforcement() {
        var onNextCalled = 0
        var onFastForwardCalled = 0
        var lastCommand = Date.distantPast

        func handle(_ phrase: String, now: Date) {
            guard now.timeIntervalSince(lastCommand) >= 3 else { return }
            if TestVoiceCommandParser.isNextVideo(phrase) {
                lastCommand = now
                onNextCalled += 1
            } else if TestVoiceCommandParser.isFastForward(phrase) {
                lastCommand = now
                onFastForwardCalled += 1
            }
        }

        let t0 = Date()
        handle("fast forward", now: t0)
        XCTAssertEqual(onFastForwardCalled, 1, "First fast forward command accepted")

        // Rapid duplicate during 3s cooldown
        handle("fast forward", now: t0.addingTimeInterval(1.0))
        XCTAssertEqual(onFastForwardCalled, 1, "Duplicate during cooldown ignored")

        // Different command during 3s cooldown
        handle("next video", now: t0.addingTimeInterval(2.0))
        XCTAssertEqual(onNextCalled, 0, "Next video during cooldown ignored")

        // Command after cooldown passes
        handle("fast forward", now: t0.addingTimeInterval(3.1))
        XCTAssertEqual(onFastForwardCalled, 2, "Command after cooldown accepted")

        // Next video after cooldown passes
        handle("next video", now: t0.addingTimeInterval(6.2))
        XCTAssertEqual(onNextCalled, 1, "Next video after cooldown accepted")
    }
}

@MainActor
final class FastForwardSeekTests: XCTestCase {
    func testDefaultIntervalAndValidation() {
        let item = TestVideoItem(id: "vid1", title: "Vid 1", color: "1", symbol: "1")
        let model = TestPlayerModel(playlist: [item])
        XCTAssertEqual(model.fastForwardInterval, 30.0, "Default fast-forward interval is 30.0s")

        model.fastForwardInterval = 15.0
        XCTAssertEqual(model.fastForwardInterval, 15.0, "Interval updates to positive value")

        model.fastForwardInterval = 0.0
        XCTAssertEqual(model.fastForwardInterval, 30.0, "Zero interval resets to default 30.0s")

        model.fastForwardInterval = -10.0
        XCTAssertEqual(model.fastForwardInterval, 30.0, "Negative interval resets to default 30.0s")
    }

    func testDurationClamping() {
        let item = TestVideoItem(id: "vid1", title: "Vid 1", color: "1", symbol: "1")
        let model = TestPlayerModel(playlist: [item], fastForwardInterval: 30.0)

        // 1. Normal forward seek
        let seek1 = model.fastForward(currentTime: 10.0, duration: 100.0)
        XCTAssertEqual(seek1, 40.0, "Seeks 10 + 30 = 40s")

        // 2. Clamp at end of video
        let seek2 = model.fastForward(currentTime: 85.0, duration: 100.0)
        XCTAssertEqual(seek2, 100.0, "Clamps to duration (100s) when seek exceeds duration")

        // 3. Already at or past duration
        let seek3 = model.fastForward(currentTime: 100.0, duration: 100.0)
        XCTAssertEqual(seek3, 100.0, "Stays at duration without exceeding")

        // 4. Infinite duration (live stream or unknown)
        let seek4 = model.fastForward(currentTime: 50.0, duration: Double.infinity)
        XCTAssertEqual(seek4, 80.0, "Seeks forward normally when duration is infinite")

        // 5. NaN duration
        let seek5 = model.fastForward(currentTime: 20.0, duration: Double.nan)
        XCTAssertEqual(seek5, 50.0, "Seeks forward safely when duration is NaN")

        // 6. Nil duration
        let seek6 = model.fastForward(currentTime: 15.0, duration: nil)
        XCTAssertEqual(seek6, 45.0, "Seeks forward safely when duration is nil")

        // 7. NaN currentTime guard
        let seek7 = model.fastForward(currentTime: Double.nan, duration: 100.0)
        XCTAssertNil(seek7, "Fails safely when currentTime is NaN")
    }

    func testEmptyPlaylistSafelyNoOps() {
        let model = TestPlayerModel(playlist: [])
        let seek = model.fastForward(currentTime: 10.0, duration: 100.0)
        XCTAssertNil(seek, "No-ops safely on empty playlist without crash")
    }

    func testUserDefaultsPersistence() {
        let defaults = UserDefaults.standard
        let original = defaults.object(forKey: "testFastForwardIntervalKey")

        defaults.set(45.0, forKey: "testFastForwardIntervalKey")
        let retrieved = defaults.double(forKey: "testFastForwardIntervalKey")
        XCTAssertEqual(retrieved, 45.0, "UserDefaults persists custom fast-forward interval")

        if let original = original {
            defaults.set(original, forKey: "testFastForwardIntervalKey")
        } else {
            defaults.removeObject(forKey: "testFastForwardIntervalKey")
        }
    }
}

