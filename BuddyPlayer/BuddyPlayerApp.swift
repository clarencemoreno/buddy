import SwiftUI
import UIKit
import WebKit
import Speech
import AVFoundation
import AVKit
import OSLog

extension Notification.Name {
    static let buddyFastForwardRequested = Notification.Name("buddyFastForwardRequested")
}

@main
struct BuddyPlayerApp: App {
    @StateObject private var model = PlayerModel()
    var body: some Scene { WindowGroup { PlayerView().environmentObject(model) } }
}

struct VideoItem: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let youtubeID: String?
    let color: String
    let symbol: String
    let localVideo: String?
    let category: Category
    let daveAvaCategory: String?

    enum Category: String, CaseIterable, Hashable {
        case cocomelon = "CoComelon"
        case abc = "ABC"
        case food = "Mukbang Kautol"
        case daveAndAva = "Dave and Ava"
        case other = "Other"
    }

    private static func inferredCategory(for title: String) -> Category {
        let text = title.lowercased()
        if text.contains("mukbang") || text.contains("kautol") || text.contains("outdoor cooking") { return .food }
        if text.contains("abc") || text.contains("alphabet") || text.contains("phonics") { return .abc }
        if text.contains("cocomelon") || text.contains("cocomelon") { return .cocomelon }
        return .other
    }

    init(id: String, title: String, youtubeID: String? = nil, color: String, symbol: String,
         localVideo: String? = nil, category: Category? = nil, daveAvaCategory: String? = nil) {
        self.id = id
        self.title = title
        self.youtubeID = youtubeID
        self.color = color
        self.symbol = symbol
        self.localVideo = localVideo
        self.category = category ?? Self.inferredCategory(for: title)
        self.daveAvaCategory = daveAvaCategory
    }

    enum CodingKeys: String, CodingKey {
        case id, title, youtubeID, color, symbol, localVideo, category, daveAvaCategory
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        youtubeID = try container.decodeIfPresent(String.self, forKey: .youtubeID)
        color = try container.decode(String.self, forKey: .color)
        symbol = try container.decode(String.self, forKey: .symbol)
        localVideo = try container.decodeIfPresent(String.self, forKey: .localVideo)
        daveAvaCategory = try container.decodeIfPresent(String.self, forKey: .daveAvaCategory)
        let explicitCategoryRaw = try container.decodeIfPresent(String.self, forKey: .category)
        category = explicitCategoryRaw.flatMap(Category.init(rawValue:)) ?? Self.inferredCategory(for: title)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(youtubeID, forKey: .youtubeID)
        try container.encode(color, forKey: .color)
        try container.encode(symbol, forKey: .symbol)
        try container.encodeIfPresent(localVideo, forKey: .localVideo)
        try container.encode(category.rawValue, forKey: .category)
        try container.encodeIfPresent(daveAvaCategory, forKey: .daveAvaCategory)
    }
}

enum MediaResolver {
    private struct OfflineManifestEntry: Decodable {
        let source_id: String
        let title: String
        let output_path: String?
    }

    // Titles for approved videos whose playlist entry predates title metadata.
    // The media filename remains the stable YouTube ID.
    private static let offlineTitleManifest: [String: String] = [
        "qAZmYj1m0qg": "Shopping Cart Song | CoComelon",
        "LPFFV8D9ZdE": "Shopping Cart Song | CoComelon",
        "HtBQTn2tlFc": "Super Muffin Man to the Rescue | CoComelon"
    ]

    static func localURL(for item: VideoItem) -> URL? {
        guard let filename = item.localVideo, !filename.isEmpty else { return nil }
        // Imported media takes precedence over an identically named bundled
        // fixture. This lets a caregiver replace a development fixture with an
        // iPad-compatible H.264/AAC copy without rebuilding the app.
        if let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let importedURL = documents.appendingPathComponent("offline_videos").appendingPathComponent(filename)
            if FileManager.default.fileExists(atPath: importedURL.path) { return importedURL }
            let documentURL = documents.appendingPathComponent(filename)
            if FileManager.default.fileExists(atPath: documentURL.path) { return documentURL }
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

    static func importedVideoItems(matching playlistItems: [VideoItem] = []) -> [VideoItem] {
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return [] }
        let folder = documents.appendingPathComponent("offline_videos", isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter({ $0.pathExtension.lowercased() == "mp4" }) else { return [] }
        let titlesByVideoID: [String: String] = Dictionary(uniqueKeysWithValues: playlistItems.compactMap { item -> (String, String)? in
            guard let youtubeID = item.youtubeID else { return nil }
            return (youtubeID, item.title)
        })
        let manifestTitles: [String: String] = {
            guard let url = Bundle.main.url(forResource: "mukbang_manifest", withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let entries = try? JSONDecoder().decode([OfflineManifestEntry].self, from: data)
            else { return [:] }
            return Dictionary(uniqueKeysWithValues: entries.map { ($0.source_id, $0.title) })
        }()
        return files.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }.map { file in
            let filename = file.lastPathComponent
            let stem = file.deletingPathExtension().lastPathComponent
            // Converted files normally retain the YouTube ID. Reuse the approved
            // playlist title when available, while keeping the filename stable.
            let friendlyTitle = manifestTitles[stem]
                ?? offlineTitleManifest[stem]
                ?? titlesByVideoID[stem].flatMap { $0.hasPrefix("Approved video") ? nil : $0 }
                ?? friendlyOfflineFilename(stem)
            return VideoItem(id: "local-\(filename)", title: friendlyTitle,
                             youtubeID: titlesByVideoID[stem] == nil ? nil : stem,
                             color: "5DBB63", symbol: "play.rectangle.fill", localVideo: filename)
        }
    }

    private static func friendlyOfflineFilename(_ stem: String) -> String {
        let lowercased = stem.lowercased()
        if lowercased.hasPrefix("video-"), let number = stem.split(separator: "-").last {
            // These staged files came from the CoComelon batch, but their
            // source IDs were not preserved during the original conversion.
            return "CoComelon Video \(number)"
        }
        return "Offline Video \(stem)"
    }

    static func hasLocalMedia(for item: VideoItem) -> Bool {
        return localURL(for: item) != nil
    }
}

/// A pure failure policy so tests can inject player states without decoding
/// media. A ready item is only shown as video once AVPlayer reports a nonzero
/// presentation size; this prevents the AVKit audio-only indicator/black view.
enum LocalPlaybackFailurePolicy {
    static func message(itemStatusRawValue: Int, itemErrorDescription: String?, hasPresentationSize: Bool?) -> String? {
        // AVPlayerItem.Status.failed.rawValue
        if itemStatusRawValue == 2 {
            return itemErrorDescription ?? "This downloaded video could not be played."
        }
        if hasPresentationSize == false {
            return "This downloaded video has no playable video track."
        }
        return nil
    }
}


@MainActor
final class PlaybackCoordinator: ObservableObject {
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.buddy.player", category: "PlaybackCoordinator")
    static let shared = PlaybackCoordinator()
    private(set) var activeSession: UUID?
    weak var activeView: WKWebView?
    func begin(_ session: UUID) { activeSession = session }
    func attach(_ view: WKWebView, session: UUID) {
        if activeView !== view { activeView?.stopLoading(); activeView?.loadHTMLString("<html><body style='background:#000'></body></html>", baseURL: nil) }
        activeView = view; activeSession = session
    }
    func stopActive() {
        command("stopVideo")
    }
    func fastForward(seconds: Double) {
        Self.logger.notice("fastForward requested: \(seconds)s, activeView is \(self.activeView != nil ? "attached" : "nil")")
        let script = """
        (function() {
            var f = document.querySelector('iframe');
            if (f && f.contentWindow) {
                window.__buddySeekOffset = \(seconds);
                f.contentWindow.postMessage(JSON.stringify({event:'listening'}), '*');
                f.contentWindow.postMessage(JSON.stringify({event:'command',func:'getCurrentTime',args:[]}), '*');
            }
        })();
        """
        activeView?.evaluateJavaScript(script) { result, error in
            if let error = error {
                Self.logger.error("fastForward evaluateJavaScript error: \(error.localizedDescription)")
            } else {
                Self.logger.notice("fastForward evaluateJavaScript succeeded")
            }
        }
    }
    func command(_ name: String, args: [Any] = []) {
        let argsJSON = (try? JSONSerialization.data(withJSONObject: args))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        let message = "document.querySelector('iframe')?.contentWindow.postMessage(JSON.stringify({event:'command',func:'\(name)',args:\(argsJSON)}), '*')"
        activeView?.evaluateJavaScript(message)
    }
    func end(_ session: UUID) { if activeSession == session { activeSession = nil } }
}

@MainActor
final class VideoPreloader {
    static let shared = VideoPreloader()
    private var cachedID: String?
    private var webView: WKWebView?
    func preload(_ id: String) {
        guard cachedID != id else { return }
        cachedID = id
        let config = WKWebViewConfiguration(); config.allowsInlineMediaPlayback = true; config.mediaTypesRequiringUserActionForPlayback = []
        let view = WKWebView(frame: .zero, configuration: config); webView = view
        let html = "<html><body style='margin:0;background:#000'><iframe width='100%' height='100%' src='https://www.youtube-nocookie.com/embed/\(id)?autoplay=0&playsinline=1&controls=0&rel=0&modestbranding=1' frameborder='0'></iframe></body></html>"
        view.loadHTMLString(html, baseURL: URL(string: "https://www.youtube-nocookie.com"))
    }
}

@MainActor
final class LocalMediaPreloader {
    static let shared = LocalMediaPreloader()
    private var queuePlayer: AVQueuePlayer?
    private var preloadedURL: URL?

    func preload(url: URL) {
        guard preloadedURL != url else { return }
        preloadedURL = url
        let item = AVPlayerItem(url: url)
        if let q = queuePlayer {
            q.removeAllItems()
            q.insert(item, after: nil)
        } else {
            queuePlayer = AVQueuePlayer(playerItem: item)
        }
        queuePlayer?.volume = 0
        // Do not call preroll(atRate:) here. AVQueuePlayer can abort when a
        // pending preroll is cancelled during an offline-mode transition.
        // Retaining the prepared AVPlayerItem still warms the local asset
        // without making the mode switch crash.
    }

    func clear() {
        queuePlayer?.removeAllItems()
        queuePlayer = nil
        preloadedURL = nil
    }
}

@MainActor
final class NarrationPlayer: NSObject, AVAudioPlayerDelegate {
    static let shared = NarrationPlayer()
    // Temporarily disabled while video playback is being validated.
    static let isEnabled = false
    private(set) var player: AVAudioPlayer?
    private(set) var playingVideoID: String?

    func play(for videoID: String) {
        guard Self.isEnabled else { return }
        guard videoID == "dWMERmTv5z0" || videoID == "ant_grasshopper" else { return }
        guard playingVideoID != videoID || player?.isPlaying != true else { return }
        stop()
        guard let url = Bundle.main.url(forResource: "carlisle_dino_00m13", withExtension: "m4a"),
              let audioPlayer = try? AVAudioPlayer(contentsOf: url) else { return }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers])
        try? session.setActive(true)
        audioPlayer.delegate = self
        audioPlayer.prepareToPlay()
        player = audioPlayer
        playingVideoID = videoID
        audioPlayer.play()
    }

    func stop() {
        player?.stop()
        player = nil
        playingVideoID = nil
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        self.player = nil
        playingVideoID = nil
    }
}

@MainActor
final class VoiceCommandController: ObservableObject {
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.buddy.player", category: "VoiceCommand")
    @Published private(set) var isListening = false
    @Published private(set) var status = "Voice control off"
    @Published private(set) var lastRecognizedPhrase = ""
    @Published var visualCue: String?
    var onNext: (() -> Void)?
    var onFastForward: (() -> Void)?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var lastCommand = Date.distantPast
    private var lastProcessedSegmentCount = 0
    private var cueDismissTask: Task<Void, Never>?
    private var isStarting = false

    func start() {
        guard !isListening, !isStarting else { return }
        Self.logger.notice("VoiceCommandController.start() invoked")
        isStarting = true
        Task { await requestPermissionsAndStart() }
    }
    func stop() {
        Self.logger.notice("VoiceCommandController.stop() invoked")
        task?.cancel(); task = nil; request = nil
        audioEngine.stop(); audioEngine.inputNode.removeTap(onBus: 0)
        isListening = false; status = "Voice control off"
        lastRecognizedPhrase = ""
        lastProcessedSegmentCount = 0
        isStarting = false
    }
    private func requestPermissionsAndStart() async {
        Self.logger.notice("requestPermissionsAndStart: requesting speech & mic permissions...")
        let speech = await withCheckedContinuation { c in SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0) } }
        let mic = await AVAudioApplication.requestRecordPermission()
        Self.logger.notice("requestPermissionsAndStart: speech=\(speech.rawValue) mic=\(mic)")
        guard speech == .authorized, mic else {
            status = "Voice permission needed"
            isStarting = false
            Self.logger.error("Permissions denied: speech=\(speech.rawValue) mic=\(mic)")
            return
        }
        guard let recognizer, recognizer.isAvailable else {
            status = "Voice recognition unavailable"
            isStarting = false
            Self.logger.error("Speech recognizer unavailable or nil")
            return
        }
        do {
            let audio = AVAudioSession.sharedInstance()
            try audio.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers, .duckOthers, .defaultToSpeaker])
            try audio.setActive(true, options: .notifyOthersOnDeactivation)
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
            self.request = request
            let input = audioEngine.inputNode
            input.removeTap(onBus: 0)
            let format = input.outputFormat(forBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                self?.request?.append(buffer)
            }
            audioEngine.prepare()
            try audioEngine.start()
            isListening = true
            isStarting = false
            status = "Listening for commands"
            lastProcessedSegmentCount = 0
            Self.logger.notice("AudioEngine started, speech recognition task attached")
            task = recognizer.recognitionTask(with: request) { [weak self] result, error in
                if let error = error {
                    Self.logger.error("recognitionTask error: \(error.localizedDescription)")
                }
                guard let result = result else { return }
                let phrase = result.bestTranscription.formattedString
                let segmentCount = result.bestTranscription.segments.count
                Task { @MainActor [weak self] in
                    self?.handleTranscriptionResult(phrase: phrase, segmentCount: segmentCount)
                }
            }
        } catch {
            Self.logger.error("requestPermissionsAndStart exception: \(error.localizedDescription)")
            status = "Voice recognition unavailable"
            stop()
        }
    }
    func handleTranscriptionResult(phrase: String, segmentCount: Int) {
        Self.logger.notice("handleTranscriptionResult: raw='\(phrase)' segments=\(segmentCount)")
        lastRecognizedPhrase = phrase
        handleRecognizedPhrase(phrase)
        lastProcessedSegmentCount = segmentCount
    }
    func showVisualCue(_ text: String) {
        visualCue = text
        cueDismissTask?.cancel()
        cueDismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if self?.visualCue == text {
                self?.visualCue = nil
            }
        }
    }
    func handleRecognizedPhrase(_ phrase: String) {
        let isNext = VoiceCommandParser.isNextVideo(phrase)
        let isFF = VoiceCommandParser.isFastForward(phrase)
        Self.logger.notice("handleRecognizedPhrase: parsed phrase='\(phrase)' -> isNext=\(isNext) isFF=\(isFF)")
        guard isNext || isFF else { return }

        let timeSinceLast = Date().timeIntervalSince(lastCommand)
        guard timeSinceLast >= 3 else {
            Self.logger.notice("Ignored voice command: cooldown active (\(String(format: "%.1f", timeSinceLast))s < 3.0s)")
            return
        }

        if isNext {
            lastCommand = Date()
            Self.logger.notice("ACCEPTED voice command: Next Video")
            showVisualCue("⏭ Next Video")
            onNext?()
        } else if isFF {
            lastCommand = Date()
            Self.logger.notice("ACCEPTED voice command: Fast Forward")
            showVisualCue("⏩ Fast Forward")
            onFastForward?()
        }
    }
}

struct VoiceCommandParser {
    static func normalize(_ phrase: String) -> String {
        phrase.lowercased()
            .replacingOccurrences(of: "[^a-z0-9 ]", with: "", options: .regularExpression)
            .split(whereSeparator: { $0 == " " })
            .joined(separator: " ")
    }

    /// Checks if a voice phrase triggers next video.
    /// Supports exact matches, phrases ending with the command, or phrases containing the key trigger.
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

    /// Checks if a voice phrase triggers fast forward.
    /// Supports exact matches, prefixes, suffixes, and contains for phrases like "fast forward", "skip forward", etc.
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

@MainActor
final class PlayerModel: ObservableObject {
    @Published var index = 0
    @Published var isTransitioning = false
    @Published var showError = false
    @Published var minimumDistance: Double { didSet { UserDefaults.standard.set(minimumDistance, forKey: "minimumDistance") } }
    @Published var cooldown: Double { didSet { UserDefaults.standard.set(cooldown, forKey: "cooldown") } }
    @Published var showNextButton: Bool { didSet { UserDefaults.standard.set(showNextButton, forKey: "showNextButton") } }
    @Published var isPlaying = true
    @Published var isChanging = false
    @Published var isLoading = true
    @Published var localPlaybackError: String?
    @Published var voiceEnabled: Bool { didSet { UserDefaults.standard.set(voiceEnabled, forKey: "voiceEnabled") } }
    @Published var offlineMode: Bool {
        didSet {
            UserDefaults.standard.set(offlineMode, forKey: "offlineMode")
            handleOfflineModeChange()
        }
    }
    @Published var fastForwardInterval: Double {
        didSet {
            if fastForwardInterval <= 0 { fastForwardInterval = 30 }
            UserDefaults.standard.set(fastForwardInterval, forKey: "fastForwardInterval")
        }
    }
    @Published private(set) var lastSwipe: String { didSet { UserDefaults.standard.set(lastSwipe, forKey: "lastSwipe") } }
    @Published var isVideoPickerPresented = false
    private var lastAccepted = Date.distantPast
    private var handledTerminalVideoID: String?
    let playlist: [VideoItem]

    var offlinePlaylist: [VideoItem] {
        playlist.filter { MediaResolver.hasLocalMedia(for: $0) }
    }

    var activePlaylist: [VideoItem] {
        offlineMode ? offlinePlaylist : playlist
    }

    var current: VideoItem? {
        guard !activePlaylist.isEmpty else { return nil }
        if index >= 0 && index < activePlaylist.count {
            return activePlaylist[index]
        }
        return activePlaylist.first
    }

    init() {
        if let url = Bundle.main.url(forResource: "playlist", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let items = try? JSONDecoder().decode([VideoItem].self, from: data), !items.isEmpty {
            let imported = MediaResolver.importedVideoItems(matching: items)
            let knownLocalNames = Set(items.compactMap(\.localVideo))
            playlist = items + imported.filter { item in
                guard let filename = item.localVideo else { return false }
                return !knownLocalNames.contains(filename)
            }
        } else {
            playlist = [VideoItem(id: "demo", title: "Demo video", youtubeID: nil, color: "5DBB63", symbol: "sun.max.fill")]
        }
        minimumDistance = UserDefaults.standard.object(forKey: "minimumDistance") as? Double ?? 80
        cooldown = UserDefaults.standard.object(forKey: "cooldown") as? Double ?? 2
        showNextButton = UserDefaults.standard.object(forKey: "showNextButton") as? Bool ?? true
        voiceEnabled = UserDefaults.standard.object(forKey: "voiceEnabled") as? Bool ?? false
        offlineMode = UserDefaults.standard.object(forKey: "offlineMode") as? Bool ?? false
        let savedFF = UserDefaults.standard.object(forKey: "fastForwardInterval") as? Double ?? 30.0
        fastForwardInterval = savedFF > 0 ? savedFF : 30.0
        lastSwipe = UserDefaults.standard.string(forKey: "lastSwipe") ?? "No swipes yet"
        preloadNext()
    }

    func preloadNext() {
        let items = activePlaylist
        guard items.count > 1 else { return }
        let nextItem = items[(index + 1) % items.count]
        if let localURL = MediaResolver.localURL(for: nextItem) {
            LocalMediaPreloader.shared.preload(url: localURL)
        } else if !offlineMode, let youtubeID = nextItem.youtubeID {
            VideoPreloader.shared.preload(youtubeID)
        }
    }

    private func handleOfflineModeChange() {
        NarrationPlayer.shared.stop()
        LocalMediaPreloader.shared.clear()
        localPlaybackError = nil
        let items = activePlaylist
        if items.isEmpty {
            index = 0
            isLoading = false
            return
        }
        if index >= items.count {
            index = 0
        }
        isLoading = true
        preloadNext()
    }

    func next(source: String = "swipe") {
        guard Date().timeIntervalSince(lastAccepted) >= cooldown, !isTransitioning, !isChanging else { return }
        let items = activePlaylist
        guard !items.isEmpty else { return }
        NarrationPlayer.shared.stop()
        localPlaybackError = nil
        lastAccepted = Date(); isPlaying = false; lastSwipe = "Accepted • \(source) • \(Date.now.formatted(date: .omitted, time: .shortened))"
        isChanging = true
        isLoading = true
        withAnimation(.easeInOut(duration: 0.35)) { isTransitioning = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) {
            withAnimation(.easeInOut(duration: 0.35)) {
                self.index = (self.index + 1) % items.count
                self.handledTerminalVideoID = nil
                self.isPlaying = true
                self.isTransitioning = false
            }
            self.preloadNext()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0.7, cooldown)) {
            withAnimation(.easeInOut(duration: 0.25)) { self.isChanging = false }
        }
    }

    /// Accept completion/failure from the player instance for the currently
    /// displayed video at most once. Old AVPlayer/WKWebView callbacks are
    /// ignored after the queue has moved on.
    func handlePlaybackTerminal(for videoID: String, source: String) {
        guard current?.id == videoID, handledTerminalVideoID != videoID else { return }
        handledTerminalVideoID = videoID
        next(source: source)
    }

    func selectVideo(item: VideoItem, source: String = "caregiver") {
        if offlineMode {
            guard MediaResolver.hasLocalMedia(for: item) else { return }
            guard let targetIndex = offlinePlaylist.firstIndex(where: { $0.id == item.id }) else { return }
            selectVideo(at: targetIndex, source: source)
        } else {
            guard let targetIndex = playlist.firstIndex(where: { $0.id == item.id }) else { return }
            selectVideo(at: targetIndex, source: source)
        }
    }

    func selectVideo(at index: Int, source: String = "caregiver") {
        let items = activePlaylist
        guard index >= 0, index < items.count, index != self.index, !isTransitioning, !isChanging else { return }
        NarrationPlayer.shared.stop()
        localPlaybackError = nil
        lastAccepted = Date(); isPlaying = false; lastSwipe = "Selected • \(source) • \(Date.now.formatted(date: .omitted, time: .shortened))"
        isChanging = true
        isLoading = true
        withAnimation(.easeInOut(duration: 0.35)) { isTransitioning = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) {
            withAnimation(.easeInOut(duration: 0.35)) { self.index = index; self.isPlaying = true; self.isTransitioning = false }
            self.preloadNext()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0.7, cooldown)) {
            withAnimation(.easeInOut(duration: 0.25)) { self.isChanging = false }
        }
    }

    func fastForward(seconds: Double? = nil, source: String = "voice") {
        let interval = seconds ?? fastForwardInterval
        guard interval > 0 else {
            Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.buddy.player", category: "PlayerModel").error("fastForward ignored: invalid interval \(interval)")
            logIgnored("invalid interval")
            return
        }
        guard current != nil, !isChanging, !isTransitioning else {
            Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.buddy.player", category: "PlayerModel").notice("fastForward ignored: player busy or no current item")
            logIgnored("player busy or no item")
            return
        }
        Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.buddy.player", category: "PlayerModel").notice("PlayerModel.fastForward: interval=\(interval)s source=\(source)")
        lastSwipe = "Fast forward +\(Int(interval))s • \(source) • \(Date.now.formatted(date: .omitted, time: .shortened))"
        NotificationCenter.default.post(name: .buddyFastForwardRequested, object: nil, userInfo: ["interval": interval])
        PlaybackCoordinator.shared.fastForward(seconds: interval)
    }

    func logIgnored(_ reason: String) { lastSwipe = "Ignored • \(reason)" }

    func reportLocalPlaybackFailure(_ message: String) {
        // A failed local asset must never leave the child on a silent black
        // screen. Stop this item safely; the full-screen touch surface remains
        // available to move to the next downloaded video.
        guard localPlaybackError == nil else { return }
        localPlaybackError = message
        isLoading = false
        isPlaying = false
        lastSwipe = "Offline video unavailable • \(message)"
    }
}

struct PlayerView: View {
    @EnvironmentObject private var model: PlayerModel
    @State private var showCaregiver = false
    @State private var dragStart: Date?
    @StateObject private var voice = VoiceCommandController()
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                if model.activePlaylist.isEmpty {
                    EmptyLocalLibraryView()
                } else if let current = model.current {
                    ZStack {
                        RoundedRectangle(cornerRadius: 20).fill(Color(hex: current.color))
                        if let localURL = MediaResolver.localURL(for: current) {
                            LocalVideoPlayerView(
                                url: localURL,
                                isPlaying: model.isPlaying,
                                onReady: {
                                    model.isLoading = false
                                    NarrationPlayer.shared.play(for: current.id)
                                },
                                onEnded: { model.handlePlaybackTerminal(for: current.id, source: "ended") },
                                onFailure: { model.reportLocalPlaybackFailure($0) }
                            )
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .id("local-\(current.id)")
                            if !model.isPlaying {
                                RoundedRectangle(cornerRadius: 20).fill(.black.opacity(0.82))
                                VStack(spacing: 16) {
                                    Image(systemName: "pause.circle.fill").font(.system(size: 72))
                                    Text("Stopped").font(.title.bold())
                                    Text("Tap Play below to continue").font(.title3)
                                }.foregroundStyle(.white)
                            }
                        } else if !model.offlineMode, let youtubeID = current.youtubeID {
                            YouTubePlayerView(
                                videoID: youtubeID,
                                isPlaying: model.isPlaying,
                                onReady: {
                                    model.isLoading = false
                                    NarrationPlayer.shared.play(for: youtubeID)
                                },
                                onEnded: { model.handlePlaybackTerminal(for: current.id, source: "ended") }
                            )
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .id("yt-\(youtubeID)-\(model.isPlaying)")
                            if !model.isPlaying {
                                RoundedRectangle(cornerRadius: 20).fill(.black.opacity(0.82))
                                VStack(spacing: 16) {
                                    Image(systemName: "pause.circle.fill").font(.system(size: 72))
                                    Text("Stopped").font(.title.bold())
                                    Text("Tap Play below to continue").font(.title3)
                                }.foregroundStyle(.white)
                            }
                        } else {
                            VStack(spacing: 24) {
                                Image(systemName: current.symbol).font(.system(size: 110)).foregroundStyle(.white.opacity(0.9))
                                Text(current.title).font(.system(size: 38, weight: .bold, design: .rounded)).foregroundStyle(.white)
                                Text("Approved video \(model.index + 1) of \(model.activePlaylist.count)").font(.title3).foregroundStyle(.white.opacity(0.85))
                            }.onAppear { model.isLoading = false }
                        }
                        if let localPlaybackError = model.localPlaybackError {
                            RoundedRectangle(cornerRadius: 20).fill(.black.opacity(0.88))
                            VStack(spacing: 14) {
                                Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 54))
                                Text("Video unavailable").font(.title.bold())
                                Text(localPlaybackError).font(.title3).multilineTextAlignment(.center)
                                Text("Tap anywhere for the next downloaded video.").font(.headline)
                            }
                            .foregroundStyle(.white)
                            .padding(36)
                        }
                        if model.isTransitioning { Color.black.opacity(0.18).clipShape(RoundedRectangle(cornerRadius: 20)) }
                        MultiTouchSurface(minimumDistance: model.minimumDistance) { model.next(source: "touch") }
                        .accessibilityLabel("Tap anywhere for next video")
                    }
                    if model.isLoading {
                        ProgressView("Loading video…")
                            .tint(.white).foregroundStyle(.white).scaleEffect(1.25)
                            .padding(24)
                            .accessibilityLabel("Loading video")
                    }
                    HStack(spacing: 28) {
                        Text("Tap or swipe any direction for next").font(.title3.weight(.medium)).foregroundStyle(.white.opacity(0.85))
                    }.padding(.bottom, 28)
                }
            }
            if model.isChanging {
                Color.black.opacity(0.38).ignoresSafeArea()
                VStack(spacing: 22) {
                    ProgressView().progressViewStyle(.circular).scaleEffect(2.0).tint(.white)
                    Text("Changing video").font(.system(size: 30, weight: .bold, design: .rounded))
                    Text("Please wait").font(.title3).foregroundStyle(.white.opacity(0.85))
                }.foregroundStyle(.white).padding(42).background(.black.opacity(0.75)).clipShape(RoundedRectangle(cornerRadius: 28))
            }
            VStack {
                HStack {
                    Button { exit(0) } label: { Image(systemName: "xmark").font(.body.weight(.semibold)).frame(width: 40, height: 40).background(.black.opacity(0.6)).foregroundStyle(.white).clipShape(Circle()) }.accessibilityLabel("Close Buddy Player")
                    Spacer()
                    Button("Caregiver") { showCaregiver = true }.font(.headline).padding(18).background(.black.opacity(0.5)).foregroundStyle(.white).clipShape(Capsule())
                }.padding()
                Spacer()
            }
            if voice.isListening {
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "mic.fill")
                            .foregroundStyle(.green)
                        Text("Listening for caregiver")
                            .lineLimit(1)
                    }
                    .font(.headline)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(.black.opacity(0.7))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())

                    if let cue = voice.visualCue {
                        Text(cue)
                            .font(.title2.bold())
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(Color.blue.opacity(0.85))
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                            .shadow(radius: 6)
                            .transition(.scale.combined(with: .opacity))
                    }
                    Spacer()
                }
                .padding(.top, 76)
                .animation(.easeInOut(duration: 0.25), value: voice.visualCue)
            }
        }
        .sheet(isPresented: $showCaregiver) { CaregiverView().environmentObject(model) }
        .preferredColorScheme(.dark).statusBarHidden(true)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onAppear {
            voice.onNext = { model.next(source: "voice") }
            voice.onFastForward = { model.fastForward(source: "voice") }
            if model.voiceEnabled { voice.start() }
        }
        .onDisappear { voice.stop(); NarrationPlayer.shared.stop() }
        .onChange(of: model.voiceEnabled) { _, enabled in if enabled { voice.start() } else { voice.stop() } }
    }
    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 1).onChanged { value in if dragStart == nil { dragStart = Date() } }
            .onEnded { value in
                defer { dragStart = nil }
                let distance = max(abs(value.translation.width), abs(value.translation.height)); let duration = Date().timeIntervalSince(dragStart ?? Date())
                guard distance >= model.minimumDistance else { model.logIgnored("distance \(Int(distance))pt") ; return }
                guard duration <= 4 else { model.logIgnored("swipe took too long"); return }
                model.next()
            }
    }
}

struct MultiTouchSurface: UIViewRepresentable {
    let minimumDistance: Double
    let onIntent: () -> Void
    func makeUIView(context: Context) -> TouchTrackingView { let view = TouchTrackingView(); view.minimumDistance = minimumDistance; view.onIntent = onIntent; return view }
    func updateUIView(_ view: TouchTrackingView, context: Context) { view.minimumDistance = minimumDistance; view.onIntent = onIntent }
}

final class TouchTrackingView: UIView {
    var minimumDistance: Double = 80
    var onIntent: (() -> Void)?
    private var touches = Set<UITouch>()
    private var startCentroid: CGPoint?
    private var startedAt: Date?
    private var triggered = false
    override init(frame: CGRect) { super.init(frame: frame); isMultipleTouchEnabled = true; isUserInteractionEnabled = true; backgroundColor = .clear; accessibilityTraits = .button }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    private func centroid() -> CGPoint? {
        guard !touches.isEmpty else { return nil }
        let points = touches.map { $0.location(in: self) }
        return CGPoint(x: points.reduce(0) { $0 + $1.x } / CGFloat(points.count), y: points.reduce(0) { $0 + $1.y } / CGFloat(points.count))
    }
    private func update() {
        guard !triggered, let start = startCentroid, let current = centroid(), let startedAt else { return }
        guard Date().timeIntervalSince(startedAt) <= 6 else { return }
        let distance = hypot(current.x - start.x, current.y - start.y)
        if distance >= minimumDistance { triggered = true; onIntent?() }
    }
    override func touchesBegan(_ newTouches: Set<UITouch>, with event: UIEvent?) {
        if touches.isEmpty { startCentroid = newTouches.first?.location(in: self); startedAt = Date(); triggered = false }
        touches.formUnion(newTouches); update()
    }
    override func touchesMoved(_ movedTouches: Set<UITouch>, with event: UIEvent?) { touches.formUnion(movedTouches); update() }
    override func touchesEnded(_ endedTouches: Set<UITouch>, with event: UIEvent?) {
        touches.subtract(endedTouches)
        if touches.isEmpty {
            if !triggered, let startedAt, Date().timeIntervalSince(startedAt) < 1 { triggered = true; onIntent?() }
            reset()
        }
    }
    override func touchesCancelled(_ cancelledTouches: Set<UITouch>, with event: UIEvent?) { touches.subtract(cancelledTouches); if touches.isEmpty { reset() } }
    private func reset() { touches.removeAll(); startCentroid = nil; startedAt = nil; triggered = false }
}

struct LocalVideoPlayerView: UIViewControllerRepresentable {
    let url: URL
    let isPlaying: Bool
    let onReady: () -> Void
    let onEnded: () -> Void
    let onFailure: (String) -> Void

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.showsPlaybackControls = false
        controller.videoGravity = .resizeAspectFill
        context.coordinator.setup(controller: controller, url: url, isPlaying: isPlaying, onReady: onReady, onEnded: onEnded, onFailure: onFailure)
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        context.coordinator.onReady = onReady
        context.coordinator.onEnded = onEnded
        context.coordinator.onFailure = onFailure
        context.coordinator.update(url: url, isPlaying: isPlaying)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    static func dismantleUIViewController(_ controller: AVPlayerViewController, coordinator: Coordinator) {
        coordinator.teardown()
    }

    final class Coordinator: NSObject {
        private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.buddy.player", category: "LocalPlayback")
        private var player: AVPlayer?
        private var currentURL: URL?
        private var statusObserver: NSKeyValueObservation?
        private var presentationSizeObserver: NSKeyValueObservation?
        private var timeControlStatusObserver: NSKeyValueObservation?
        private var endObserver: NSObjectProtocol?
        private var fastForwardObserver: NSObjectProtocol?
        private var videoTrackDeadline: DispatchWorkItem?
        var onReady: (() -> Void)?
        var onEnded: (() -> Void)?
        var onFailure: ((String) -> Void)?
        private var didCallReady = false
        private var didReportFailure = false
        // Keep a strong reference while the coordinator owns the AVPlayer.
        // Audio can continue even when a prematurely released layer stops
        // rendering video frames.
        private weak var controller: AVPlayerViewController?

        func setup(controller: AVPlayerViewController, url: URL, isPlaying: Bool, onReady: @escaping () -> Void, onEnded: @escaping () -> Void, onFailure: @escaping (String) -> Void) {
            self.onReady = onReady
            self.onEnded = onEnded
            self.onFailure = onFailure
            self.controller = controller
            controller.view.backgroundColor = .black
            load(url: url, isPlaying: isPlaying)
        }

        func update(url: URL, isPlaying: Bool) {
            if currentURL != url {
                load(url: url, isPlaying: isPlaying)
            } else {
                if isPlaying {
                    player?.play()
                } else {
                    player?.pause()
                }
            }
        }

        private func load(url: URL, isPlaying: Bool) {
            teardown()
            currentURL = url
            didCallReady = false
            didReportFailure = false
            let item = AVPlayerItem(url: url)
            let avPlayer = AVPlayer(playerItem: item)
            avPlayer.actionAtItemEnd = .none
            self.player = avPlayer
            controller?.player = avPlayer

            statusObserver = item.observe(\.status, options: [.initial, .new]) { [weak self] playerItem, _ in
                Task { @MainActor [weak self] in
                    guard let self = self else { return }
                    self.log("item.status=\(self.statusDescription(playerItem.status)) error=\(playerItem.error?.localizedDescription ?? "none") url=\(url.lastPathComponent)")
                    if playerItem.status == .readyToPlay, !self.didCallReady {
                        self.didCallReady = true
                        self.onReady?()
                        if isPlaying { self.player?.play() }
                    } else if playerItem.status == .failed {
                        self.fail(LocalPlaybackFailurePolicy.message(
                            itemStatusRawValue: playerItem.status.rawValue,
                            itemErrorDescription: playerItem.error?.localizedDescription,
                            hasPresentationSize: nil
                        ) ?? "This downloaded video could not be played.")
                    }
                }
            }

            presentationSizeObserver = item.observe(\.presentationSize, options: [.initial, .new]) { [weak self] playerItem, _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    let size = playerItem.presentationSize
                    self.log("item.presentationSize=\(Int(size.width))x\(Int(size.height)) url=\(url.lastPathComponent)")
                    if size.width > 0, size.height > 0 { self.videoTrackDeadline?.cancel() }
                }
            }

            timeControlStatusObserver = avPlayer.observe(\.timeControlStatus, options: [.initial, .new]) { [weak self] player, _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.log("player.timeControlStatus=\(self.timeControlDescription(player.timeControlStatus)) url=\(url.lastPathComponent)")
                }
            }

            let deadline = DispatchWorkItem { [weak self, weak item] in
                guard let self, let item, self.currentURL == url, !self.didReportFailure else { return }
                let size = item.presentationSize
                if let message = LocalPlaybackFailurePolicy.message(
                    itemStatusRawValue: item.status.rawValue,
                    itemErrorDescription: item.error?.localizedDescription,
                    hasPresentationSize: size.width > 0 && size.height > 0
                ) {
                    self.fail(message)
                }
            }
            videoTrackDeadline = deadline
            DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: deadline)

            // Deterministic simulator/device test seam. It never activates in
            // normal use and exercises the same failure path as a corrupt or
            // unsupported local asset.
            if ProcessInfo.processInfo.arguments.contains("--mock-local-video-failure") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                    self?.fail("Injected local playback failure for testing.")
                }
            }

            endObserver = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: item,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.onEnded?()
                }
            }

            fastForwardObserver = NotificationCenter.default.addObserver(
                forName: .buddyFastForwardRequested,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                guard let coordinator = self else { return }
                Task { @MainActor [weak coordinator] in
                    guard let coordinator = coordinator, let player = coordinator.player, let currentItem = player.currentItem else {
                        Coordinator.logger.error("fastForwardObserver: player or currentItem is nil")
                        return
                    }
                    let interval = (notification.userInfo?["interval"] as? Double) ?? 30.0
                    let currentTime = player.currentTime().seconds
                    guard !currentTime.isNaN else {
                        Coordinator.logger.error("fastForwardObserver: currentTime is NaN")
                        return
                    }
                    let duration = currentItem.duration.seconds
                    let targetSeconds: Double
                    if duration.isFinite && !duration.isNaN && duration > 0 {
                        targetSeconds = min(currentTime + interval, duration)
                    } else {
                        targetSeconds = currentTime + interval
                    }
                    let clamped = max(0, targetSeconds)
                    Coordinator.logger.notice("fastForwardObserver: AVPlayer seeking from \(String(format: "%.1f", currentTime))s to \(String(format: "%.1f", clamped))s (duration: \(String(format: "%.1f", duration))s)")
                    let seekTime = CMTime(seconds: clamped, preferredTimescale: 600)
                    player.seek(to: seekTime, toleranceBefore: .zero, toleranceAfter: .zero) { completed in
                        Coordinator.logger.notice("fastForwardObserver: AVPlayer seek completed=\(completed)")
                    }
                }
            }

            if isPlaying { avPlayer.play() }
        }

        private func fail(_ message: String) {
            guard !didReportFailure else { return }
            didReportFailure = true
            videoTrackDeadline?.cancel()
            log("FAILED: \(message)")
            player?.pause()
            controller?.player = nil
            onFailure?(message)
        }

        private func statusDescription(_ status: AVPlayerItem.Status) -> String {
            switch status { case .unknown: return "unknown"; case .readyToPlay: return "readyToPlay"; case .failed: return "failed"; @unknown default: return "unknown future status" }
        }

        private func timeControlDescription(_ status: AVPlayer.TimeControlStatus) -> String {
            switch status { case .paused: return "paused"; case .waitingToPlayAtSpecifiedRate: return "waiting"; case .playing: return "playing"; @unknown default: return "unknown future status" }
        }

        private func log(_ message: String) {
            Self.logger.notice("\(message, privacy: .public)")
        }

        func teardown() {
            statusObserver?.invalidate()
            statusObserver = nil
            presentationSizeObserver?.invalidate()
            presentationSizeObserver = nil
            timeControlStatusObserver?.invalidate()
            timeControlStatusObserver = nil
            videoTrackDeadline?.cancel()
            videoTrackDeadline = nil
            if let endObserver = endObserver {
                NotificationCenter.default.removeObserver(endObserver)
                self.endObserver = nil
            }
            if let fastForwardObserver = fastForwardObserver {
                NotificationCenter.default.removeObserver(fastForwardObserver)
                self.fastForwardObserver = nil
            }
            player?.pause()
            player = nil
            controller?.player = nil
            currentURL = nil
            didCallReady = false
            didReportFailure = false
        }
    }
}

struct EmptyLocalLibraryView: View {
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "arrow.down.circle.dotted")
                .font(.system(size: 80))
                .foregroundStyle(.secondary)
            Text("No Offline Videos")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text("There are no downloaded videos available offline.\nOpen Caregiver settings to switch to online mode.")
                .font(.title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.75))
                .padding(.horizontal, 48)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

struct YouTubePlayerView: UIViewRepresentable {
    let videoID: String
    let isPlaying: Bool
    let onReady: () -> Void
    let onEnded: () -> Void
    func makeUIView(context: Context) -> WKWebView {
        context.coordinator.onReady = onReady
        context.coordinator.onEnded = onEnded
        PlaybackCoordinator.shared.begin(context.coordinator.sessionID)
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.userContentController.add(context.coordinator, name: "playerEvent")
        let view = WKWebView(frame: .zero, configuration: config)
        view.scrollView.isScrollEnabled = false
        view.allowsBackForwardNavigationGestures = false
        view.navigationDelegate = context.coordinator
        PlaybackCoordinator.shared.attach(view, session: context.coordinator.sessionID)
        return view
    }
    func updateUIView(_ view: WKWebView, context: Context) {
        context.coordinator.onReady = onReady
        context.coordinator.onEnded = onEnded
        PlaybackCoordinator.shared.begin(context.coordinator.sessionID)
        if context.coordinator.loadedID == videoID {
            guard context.coordinator.loadedPlaying != isPlaying else { return }
            context.coordinator.loadedPlaying = isPlaying
            let command = isPlaying ? "playVideo" : "stopVideo"
            view.evaluateJavaScript("document.querySelector('iframe')?.contentWindow.postMessage(JSON.stringify({event:'command',func:'\(command)',args:[]}), '*')")
            return
        }
        guard context.coordinator.loadedID != videoID else { return }
        context.coordinator.loadedID = videoID; context.coordinator.loadedPlaying = isPlaying
        let html = """
        <!doctype html><html><head><meta name='viewport' content='width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no'><style>html,body{width:100%;height:100%;margin:0;background:#000;overflow:hidden}iframe{display:block;width:100%;height:100%;border:0}</style></head>
        <body><iframe id='player' src='https://www.youtube-nocookie.com/embed/\(videoID)?autoplay=\(isPlaying ? 1 : 0)&playsinline=1&mute=0&rel=0&modestbranding=1&controls=0&enablejsapi=1&origin=https%3A%2F%2Fwww.youtube-nocookie.com' allow='autoplay; encrypted-media' allowfullscreen></iframe><script>
        window.addEventListener('message', function(e) {
            try {
                var d = typeof e.data === 'string' ? JSON.parse(e.data) : e.data;
                if (!d) return;
                if (d.event === 'onStateChange' && d.info === 0) {
                    window.webkit.messageHandlers.playerEvent.postMessage('ended');
                }
                if (d.event === 'onError') {
                    window.webkit.messageHandlers.playerEvent.postMessage('error');
                }
                if (d.info !== undefined && typeof d.info === 'number' && window.__buddySeekOffset) {
                    var offset = window.__buddySeekOffset;
                    window.__buddySeekOffset = null;
                    var newTime = Math.max(0, d.info + offset);
                    var f = document.querySelector('iframe');
                    if (f && f.contentWindow) {
                        f.contentWindow.postMessage(JSON.stringify({event: 'command', func: 'seekTo', args: [newTime, true]}), '*');
                    }
                }
            } catch(x) {}
        });
        </script></body></html>
        """
        view.loadHTMLString(html, baseURL: URL(string: "https://www.youtube-nocookie.com"))
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.stopLoading()
        view.navigationDelegate = nil
        view.configuration.userContentController.removeScriptMessageHandler(forName: "playerEvent")
        view.loadHTMLString("<html><body style='background:#000'></body></html>", baseURL: nil)
        PlaybackCoordinator.shared.end(coordinator.sessionID)
    }
    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        private static var mockConsumed = false
        let sessionID = UUID()
        var loadedID: String?
        var loadedPlaying: Bool?
        var onReady: (() -> Void)?
        var onEnded: (() -> Void)?
        private var didAdvanceForPlayback = false
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "playerEvent", let event = message.body as? String else { return }
            guard !didAdvanceForPlayback else { return }
            if event == "ended" || event == "error" { didAdvanceForPlayback = true; onEnded?() }
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            didAdvanceForPlayback = false
            onReady?()
            webView.evaluateJavaScript("var f=document.querySelector('iframe'); if(f){f.contentWindow.postMessage(JSON.stringify({event:'command',func:'setVolume',args:[60]}),'*'); f.contentWindow.postMessage(JSON.stringify({event:'command',func:'playVideo',args:[]}), '*')}")
            let arguments = ProcessInfo.processInfo.arguments
            if !Self.mockConsumed && (arguments.contains("--mock-video-ended") || arguments.contains("--mock-video-error")) {
                let event = arguments.contains("--mock-video-ended") ? "ended" : "error"
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                    guard let self, !self.didAdvanceForPlayback else { return }
                    Self.mockConsumed = true
                    self.didAdvanceForPlayback = true
                    self.onEnded?()
                    _ = event
                }
            }
        }
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            decisionHandler(navigationAction.navigationType == .other ? .allow : .cancel)
        }
    }
}

struct CaregiverView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var model: PlayerModel
    @State private var isPickerPresented = false
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Form {
                    Section("Playback mode") {
                        Toggle("Offline mode", isOn: $model.offlineMode)
                        Text(model.offlineMode ? "Playing only bundled local videos. Network access disabled." : "Online mode with YouTube playback and local fallback.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Section("Swipe sensitivity") {
                        VStack(alignment: .leading) {
                            Text("Minimum distance: \(Int(model.minimumDistance)) pt")
                            Slider(value: $model.minimumDistance, in: 40...300, step: 10)
                        }
                        VStack(alignment: .leading) {
                            Text("Cooldown: \(model.cooldown, specifier: "%.1f") sec")
                            Slider(value: $model.cooldown, in: 0...10, step: 0.5)
                        }
                    }
                    Section("Child controls") { Toggle("Show large Next button", isOn: $model.showNextButton) }
                    Section("Voice control") {
                        Toggle("Listen for voice commands", isOn: $model.voiceEnabled)
                        Text("Supports “Next video” and “Fast forward”. No audio is recorded.").font(.footnote).foregroundStyle(.secondary)
                    }
                    Section("Fast forward") {
                        Stepper("Interval: \(Int(model.fastForwardInterval)) sec", value: $model.fastForwardInterval, in: 5...120, step: 5)
                            .accessibilityIdentifier("fastForwardIntervalStepper")
                        Text("Voice command jumps forward by this amount.").font(.footnote).foregroundStyle(.secondary)
                    }
                    Section("Local swipe log") { Text(model.lastSwipe).font(.callout).foregroundStyle(.secondary) }
                    
                    // Extra spacer so the bottom items are never covered by the picker button
                    Section {
                        Color.clear.frame(height: 60)
                    }
                    .listRowBackground(Color.clear)
                }
                Button { isPickerPresented.toggle() } label: {
                    Image(systemName: isPickerPresented ? "chevron.up" : "chevron.down")
                        .font(.body.weight(.semibold)).frame(width: 44, height: 44)
                }
                .accessibilityLabel(isPickerPresented ? "Hide video list" : "Show video list")
                .accessibilityIdentifier("videoPickerButton")
                .foregroundStyle(.white).background(.black.opacity(0.75)).clipShape(Circle()).padding(.bottom, 18)
                if isPickerPresented { CaregiverVideoPickerView(isPresented: $isPickerPresented).environmentObject(model) }
            }
            .navigationTitle("Caregiver settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}

struct CaregiverVideoPickerView: View {
    @EnvironmentObject private var model: PlayerModel
    @Binding var isPresented: Bool
    private var eligibleItems: [VideoItem] {
        model.playlist.filter { item in
            if model.offlineMode { return MediaResolver.hasLocalMedia(for: item) }
            return item.youtubeID != nil
        }
    }
    private var groupedItems: [(VideoItem.Category, [VideoItem])] {
        VideoItem.Category.allCases.compactMap { category in
            let items = eligibleItems.filter { $0.category == category }
            return items.isEmpty ? nil : (category, items)
        }
    }
    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(.secondary).frame(width: 40, height: 5).padding(.vertical, 10)
            HStack {
                Text(model.offlineMode ? "Approved videos (Offline)" : "Approved videos").font(.headline)
                Spacer()
                Text("\(eligibleItems.count) available").foregroundStyle(.secondary)
            }.padding(.horizontal)
            ScrollView {
                LazyVStack(spacing: 8) {
                    if eligibleItems.isEmpty {
                        Text(model.offlineMode ? "No offline videos available." : "No online videos available.")
                            .foregroundStyle(.secondary).padding(.vertical, 32)
                            .accessibilityIdentifier("videoPickerEmptyState")
                    }
                    ForEach(groupedItems, id: \.0) { category, items in
                        Section {
                            ForEach(items) { item in
                        let isLocal = MediaResolver.hasLocalMedia(for: item)
                        let isCurrent = model.current?.id == item.id
                        let isDisabled = model.isChanging || model.isTransitioning
                        Button {
                            guard !isDisabled, !isCurrent else { return }
                            model.selectVideo(item: item)
                            isPresented = false
                        } label: {
                            HStack(spacing: 12) {
                                if let youtubeID = item.youtubeID, let url = URL(string: "https://i.ytimg.com/vi/\(youtubeID)/hqdefault.jpg") {
                                    AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: { Color.gray.opacity(0.3) }
                                        .frame(width: 96, height: 54).clipShape(RoundedRectangle(cornerRadius: 8))
                                } else {
                                    RoundedRectangle(cornerRadius: 8).fill(Color(hex: item.color))
                                        .frame(width: 96, height: 54)
                                        .overlay(Image(systemName: item.symbol).foregroundStyle(.white))
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title).font(.body.weight(.medium)).lineLimit(2)
                                    HStack(spacing: 6) {
                                        if isLocal {
                                            Label("Offline ready", systemImage: "arrow.down.circle.fill")
                                                .font(.caption2.bold())
                                                .foregroundStyle(.green)
                                        } else {
                                            Label("Remote only", systemImage: "wifi")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                        if model.offlineMode && !isLocal {
                                            Text("• Unavailable offline").font(.caption2).foregroundStyle(.red.opacity(0.8))
                                        }
                                    }
                                }
                                Spacer()
                                if isCurrent {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.accentColor)
                                }
                            }
                            .padding(10)
                            .foregroundStyle(.primary)
                            .background(isCurrent ? Color.accentColor.opacity(0.2) : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .opacity(model.offlineMode && !isLocal ? 0.45 : 1.0)
                        }
                        .disabled(isDisabled)
                        .accessibilityLabel("\(item.title)\(isLocal ? ", offline ready" : ", remote only")")
                        .accessibilityAddTraits(isCurrent ? .isSelected : [])
                            }
                        } header: {
                            HStack { Text(category.rawValue).font(.headline); Spacer(); Text("\(items.count)").foregroundStyle(.secondary) }
                                .textCase(nil).padding(.top, 8)
                        }
                    }
                }.padding()
            }
        }
        // Reserve a real viewport for the picker. A max-only constraint can be
        // compressed by the settings List on some simulator sheet layouts,
        // making the scroll view appear to contain only a partial list.
        .frame(maxWidth: .infinity)
        .frame(height: min(600, max(300, UIScreen.main.bounds.height * 0.52)))
        .layoutPriority(1)
        .background(.regularMaterial).clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(radius: 20).padding(.horizontal, 12).padding(.bottom, 70)
        .transition(.move(edge: .bottom).combined(with: .opacity)).zIndex(2)
    }
}

extension Color { init(hex: String) { self.init(red: Double(Int(hex.prefix(2), radix: 16) ?? 0)/255, green: Double(Int(hex.dropFirst(2).prefix(2), radix: 16) ?? 0)/255, blue: Double(Int(hex.dropFirst(4), radix: 16) ?? 0)/255) } }
