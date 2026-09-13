import SwiftUI
import UIKit
import WebKit
import Speech
import AVFoundation

@main
struct BuddyPlayerApp: App {
    @StateObject private var model = PlayerModel()
    var body: some Scene { WindowGroup { PlayerView().environmentObject(model) } }
}

struct VideoItem: Identifiable, Codable {
    let id: String
    let title: String
    let youtubeID: String?
    let color: String
    let symbol: String
}

@MainActor
final class PlaybackCoordinator: ObservableObject {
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
    func command(_ name: String) {
        let message = "document.querySelector('iframe')?.contentWindow.postMessage(JSON.stringify({event:'command',func:'\(name)',args:[]}), '*')"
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
final class VoiceCommandController: ObservableObject {
    @Published private(set) var isListening = false
    @Published private(set) var status = "Voice control off"
    var onNext: (() -> Void)?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var lastCommand = Date.distantPast
    private var isStarting = false

    func start() {
        guard !isListening, !isStarting else { return }
        isStarting = true
        Task { await requestPermissionsAndStart() }
    }
    func stop() {
        task?.cancel(); task = nil; request = nil
        audioEngine.stop(); audioEngine.inputNode.removeTap(onBus: 0)
        isListening = false; status = "Voice control off"
        isStarting = false
    }
    private func requestPermissionsAndStart() async {
        let speech = await withCheckedContinuation { c in SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0) } }
        let mic = await AVAudioApplication.requestRecordPermission()
        guard speech == .authorized, mic else { status = "Voice permission needed"; isStarting = false; return }
        guard let recognizer, recognizer.isAvailable else { status = "Voice recognition unavailable"; isStarting = false; return }
        do {
            let audio = AVAudioSession.sharedInstance(); try audio.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers, .duckOthers, .defaultToSpeaker]); try audio.setActive(true, options: .notifyOthersOnDeactivation)
            let request = SFSpeechAudioBufferRecognitionRequest(); request.shouldReportPartialResults = true; request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition; self.request = request
            let input = audioEngine.inputNode; input.removeTap(onBus: 0); let format = input.outputFormat(forBus: 0); input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in self?.request?.append(buffer) }
            audioEngine.prepare(); try audioEngine.start(); isListening = true; isStarting = false; status = "Listening for Next video"
            task = recognizer.recognitionTask(with: request) { [weak self] result, _ in
                guard let phrase = result?.bestTranscription.formattedString else { return }
                Task { @MainActor [weak self] in self?.handleRecognizedPhrase(phrase) }
            }
        } catch { status = "Voice recognition unavailable"; stop() }
    }
    func handleRecognizedPhrase(_ phrase: String) {
        guard VoiceCommandParser.isNextVideo(phrase), Date().timeIntervalSince(lastCommand) >= 3 else { return }
        lastCommand = Date(); onNext?()
    }
}

struct VoiceCommandParser {
    static func isNextVideo(_ phrase: String) -> Bool {
        let normalized = phrase.lowercased()
            .replacingOccurrences(of: "[^a-z ]", with: "", options: .regularExpression)
            .split(whereSeparator: { $0 == " " })
            .joined(separator: " ")
        return normalized == "next video"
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
    @Published var voiceEnabled: Bool { didSet { UserDefaults.standard.set(voiceEnabled, forKey: "voiceEnabled") } }
    @Published private(set) var lastSwipe: String { didSet { UserDefaults.standard.set(lastSwipe, forKey: "lastSwipe") } }
    @Published var isVideoPickerPresented = false
    private var lastAccepted = Date.distantPast
    let playlist: [VideoItem]
    init() {
        if let url = Bundle.main.url(forResource: "playlist", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let items = try? JSONDecoder().decode([VideoItem].self, from: data), !items.isEmpty {
            playlist = items
        } else {
            playlist = [VideoItem(id: "demo", title: "Demo video", youtubeID: nil, color: "5DBB63", symbol: "sun.max.fill")]
        }
        minimumDistance = UserDefaults.standard.object(forKey: "minimumDistance") as? Double ?? 80
        cooldown = UserDefaults.standard.object(forKey: "cooldown") as? Double ?? 2
        showNextButton = UserDefaults.standard.object(forKey: "showNextButton") as? Bool ?? true
        voiceEnabled = UserDefaults.standard.object(forKey: "voiceEnabled") as? Bool ?? false
        if playlist.count > 1, let id = playlist[1].youtubeID { VideoPreloader.shared.preload(id) }
        lastSwipe = UserDefaults.standard.string(forKey: "lastSwipe") ?? "No swipes yet"
    }
    var current: VideoItem { playlist[index] }
    func next(source: String = "swipe") {
        guard Date().timeIntervalSince(lastAccepted) >= cooldown, !isTransitioning, !isChanging else { return }
        lastAccepted = Date(); isPlaying = false; lastSwipe = "Accepted • \(source) • \(Date.now.formatted(date: .omitted, time: .shortened))"
        isChanging = true
        isLoading = true
        withAnimation(.easeInOut(duration: 0.35)) { isTransitioning = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) {
            withAnimation(.easeInOut(duration: 0.35)) { self.index = (self.index + 1) % self.playlist.count; self.isPlaying = true; self.isTransitioning = false }
            if self.playlist.count > 1, let id = self.playlist[(self.index + 1) % self.playlist.count].youtubeID { VideoPreloader.shared.preload(id) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0.7, cooldown)) {
            withAnimation(.easeInOut(duration: 0.25)) { self.isChanging = false }
        }
    }
    func selectVideo(at index: Int, source: String = "caregiver") {
        guard index >= 0, index < playlist.count, index != self.index, !isTransitioning, !isChanging else { return }
        lastAccepted = Date(); isPlaying = false; lastSwipe = "Selected • \(source) • \(Date.now.formatted(date: .omitted, time: .shortened))"
        isChanging = true
        isLoading = true
        withAnimation(.easeInOut(duration: 0.35)) { isTransitioning = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) {
            withAnimation(.easeInOut(duration: 0.35)) { self.index = index; self.isPlaying = true; self.isTransitioning = false }
            if self.playlist.count > 1, let id = self.playlist[(self.index + 1) % self.playlist.count].youtubeID { VideoPreloader.shared.preload(id) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0.7, cooldown)) {
            withAnimation(.easeInOut(duration: 0.25)) { self.isChanging = false }
        }
    }
    func logIgnored(_ reason: String) { lastSwipe = "Ignored • \(reason)" }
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
                ZStack {
                    RoundedRectangle(cornerRadius: 20).fill(Color(hex: model.current.color))
                    if let youtubeID = model.current.youtubeID {
                        YouTubePlayerView(videoID: youtubeID, isPlaying: model.isPlaying, onReady: { model.isLoading = false }, onEnded: { model.next(source: "ended") })
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .id("\(youtubeID)-\(model.isPlaying)")
                        if !model.isPlaying {
                            RoundedRectangle(cornerRadius: 20).fill(.black.opacity(0.82))
                            VStack(spacing: 16) {
                                Image(systemName: "pause.circle.fill").font(.system(size: 72))
                                Text("Stopped").font(.title.bold())
                                Text("Tap Play below to continue").font(.title3)
                            }.foregroundStyle(.white)
                    }
                    } else { VStack(spacing: 24) {
                        Image(systemName: model.current.symbol).font(.system(size: 110)).foregroundStyle(.white.opacity(0.9))
                        Text(model.current.title).font(.system(size: 38, weight: .bold, design: .rounded)).foregroundStyle(.white)
                        Text("Approved video \(model.index + 1) of \(model.playlist.count)").font(.title3).foregroundStyle(.white.opacity(0.85))
                    }.onAppear { model.isLoading = false } }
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
                VStack { HStack { Image(systemName: "mic.fill"); Text("Listening for caregiver") }.font(.headline).padding(.horizontal, 18).padding(.vertical, 12).background(.black.opacity(0.65)).foregroundStyle(.white).clipShape(Capsule()); Spacer() }.padding(.top, 76)
            }
        }
        .sheet(isPresented: $showCaregiver) { CaregiverView().environmentObject(model) }
        .preferredColorScheme(.dark).statusBarHidden(true)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onAppear { voice.onNext = { model.next(source: "voice") }; if model.voiceEnabled { voice.start() } }
        .onDisappear { voice.stop() }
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
        <body><iframe id='player' src='https://www.youtube-nocookie.com/embed/\(videoID)?autoplay=\(isPlaying ? 1 : 0)&playsinline=1&mute=0&rel=0&modestbranding=1&controls=0&enablejsapi=1&origin=https%3A%2F%2Fwww.youtube-nocookie.com' allow='autoplay; encrypted-media' allowfullscreen></iframe><script>window.addEventListener('message',function(e){try{var d=typeof e.data==='string'?JSON.parse(e.data):e.data;if(d&&d.event==='onStateChange'&&d.info===0)window.webkit.messageHandlers.playerEvent.postMessage('ended');if(d&&d.event==='onError')window.webkit.messageHandlers.playerEvent.postMessage('error')}catch(x){}});</script></body></html>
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
    @EnvironmentObject private var model: PlayerModel
    @State private var isPickerPresented = false
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Form {
                    Section("Swipe sensitivity") { VStack(alignment: .leading) { Text("Minimum distance: \(Int(model.minimumDistance)) pt"); Slider(value: $model.minimumDistance, in: 40...300, step: 10) }; VStack(alignment: .leading) { Text("Cooldown: \(model.cooldown, specifier: "%.1f") sec"); Slider(value: $model.cooldown, in: 0...10, step: 0.5) } }
                    Section("Child controls") { Toggle("Show large Next button", isOn: $model.showNextButton) }
                    Section("Voice control") { Toggle("Listen for ‘Next video’", isOn: $model.voiceEnabled); Text("Optional caregiver command. No audio is recorded.").font(.footnote).foregroundStyle(.secondary) }
                    Section("Local swipe log") { Text(model.lastSwipe).font(.callout).foregroundStyle(.secondary) }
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
        }
    }
}

struct CaregiverVideoPickerView: View {
    @EnvironmentObject private var model: PlayerModel
    @Binding var isPresented: Bool
    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(.secondary).frame(width: 40, height: 5).padding(.vertical, 10)
            HStack { Text("Approved videos").font(.headline); Spacer(); Text("\(model.playlist.count)").foregroundStyle(.secondary) }.padding(.horizontal)
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(Array(model.playlist.enumerated()), id: \.element.id) { index, item in
                        Button {
                            guard index != model.index, !model.isChanging, !model.isTransitioning else { return }
                            model.selectVideo(at: index); isPresented = false
                        } label: {
                            HStack(spacing: 12) {
                                if let youtubeID = item.youtubeID, let url = URL(string: "https://i.ytimg.com/vi/\(youtubeID)/hqdefault.jpg") { AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: { Color.gray.opacity(0.3) }.frame(width: 96, height: 54).clipShape(RoundedRectangle(cornerRadius: 8)) }
                                VStack(alignment: .leading) { Text(item.title).font(.body.weight(.medium)); Text("Video \(index + 1) of \(model.playlist.count)").font(.caption).foregroundStyle(.secondary) }
                                Spacer(); if index == model.index { Image(systemName: "checkmark.circle.fill") }
                            }.padding(10).foregroundStyle(.primary).background(index == model.index ? Color.accentColor.opacity(0.2) : Color.clear).clipShape(RoundedRectangle(cornerRadius: 10))
                        }.disabled(model.isChanging || model.isTransitioning).accessibilityLabel("\(item.title), video \(index + 1) of \(model.playlist.count)").accessibilityAddTraits(index == model.index ? .isSelected : [])
                    }
                }.padding()
            }
        }.frame(maxWidth: .infinity).frame(maxHeight: 600).background(.regularMaterial).clipShape(RoundedRectangle(cornerRadius: 20)).shadow(radius: 20).padding(.horizontal, 12).padding(.bottom, 70)
            .transition(.move(edge: .bottom).combined(with: .opacity)).zIndex(2)
    }
}

extension Color { init(hex: String) { self.init(red: Double(Int(hex.prefix(2), radix: 16) ?? 0)/255, green: Double(Int(hex.dropFirst(2).prefix(2), radix: 16) ?? 0)/255, blue: Double(Int(hex.dropFirst(4), radix: 16) ?? 0)/255) } }
