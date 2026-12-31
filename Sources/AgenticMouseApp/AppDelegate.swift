import AppKit
import Carbon
import class CodexModelBarCore.DiagnosticLog
import ScimitarKit
import ScimitarUI
import ServiceManagement

/// Wires the whole helper together.
///
/// Startup is intentionally forgiving: the app runs with whichever subsystems
/// are available. No iCUE means no lighting and no multi-tap, but the menu bar
/// still explains why. Nothing is ever half-enabled silently.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    nonisolated static let wakeNotifications = [
        NSWorkspace.didWakeNotification,
        NSWorkspace.screensDidWakeNotification,
    ]

    private struct PendingSpaceDiagnostic {
        let source: MouseSource
        let actionTitle: String
        let detentCount: Int
        let sentAt: TimeInterval
        let generation: UInt64
    }

    private let logSink: LogSink
    private let gestureTrace = DevelopmentGestureTrace.installed()
    private var log: Log
    private var runtimeRetention = ApplicationRuntimeRetention()

    private var configuration: AppConfiguration = .default
    private var configurationURL = ConfigurationLoader.defaultConfigurationURL
    private var configurationWarnings: [String] = []

    private var statusItem: StatusItemController?
    private let controlState = AgenticMouseControlState()
    private let setupQueue = DispatchQueue(label: "com.ethansk.agentic-mouse.setup", qos: .utility)
    private var setupCheckInFlight = false
    private var setupLastChecked: TimeInterval = -.infinity
    private var setupHasChecked = false
    private var setupConfigurationWriteInProgress = false
    private var corsairButtonTransportReady = false
    private var setupICUEInstalled = false
    private var intentionalQuitDisarmed = false
    private lazy var controlWindow: AgenticMouseWindowController = {
        let controller = AgenticMouseWindowController(state: controlState)
        controller.onRefresh = { [weak self] in self?.refreshStatus() }
        controller.onQuit = { [weak self] in self?.quit() }
        return controller
    }()
    private let launchAtLoginController = LaunchAtLoginController()
    private var launchAtLoginState = "unknown"
    private var isQuitInProgress = false
    private var updater: AppUpdater?
    private var updatePrepared = false
    private static let updateLegendsKey = "updateRestoreDefaultLegends"
    private var keypadHUDPresenters: [MouseSource: AppKitHUDPresenter] = [:]
    private var modeHUDPresenters: [MouseSource: AppKitModeHUDPresenter] = [:]
    /// Shared across both source HUDs and app-mode resolution so an installed
    /// app icon is loaded and sampled only once per process lifetime.
    private let appIconProvider = WorkspaceModeHUDAppIconProvider()

    private let permission = AccessibilityPermission()
    private var targetResolvers: [MouseSource: TextTargetResolving] = [:]
    private var focusMonitor: FocusMonitoring?
    private var runtimeHealthMonitor: RuntimeHealthMonitor?
    private var corsairHardwarePresent = CorsairDevicePresence.isPresent()
    private var wheelChordLastProblem: String?
    private var karabinerReceiverLastProblem: String?

    private var lightingController: ICUELightingController?
    private var lightingCoordinator: LightingCoordinator?
    private var razerLightingController: RazerVendorLightingController?
    private var razerRecoveryMonitor: RazerDeviceRecoveryMonitor?
    private var multiTapCoordinators: [MouseSource: MultiTapCoordinator] = [:]
    private var colorProofCoordinator: ColorProofCoordinator?
    private var modePickerCoordinators: [MouseSource: ModePickerCoordinator] = [:]
    /// Drives the separate `.wand` coordinator from the wand receiver's
    /// selection gestures. The wand never arms the shared Quartz wheel tap;
    /// its held-wheel cards use this private chord instead.
    private var wandSelectionController: WandSelectionController?
    private var wandPersistentController: WandPersistentController?
    private let wandReviewIndicator = WandReviewIndicator()
    private lazy var wandChatCreationStatus: WandChatCreationStatusController = {
        let controller = WandChatCreationStatusController(
            scheduler: DispatchTickScheduler(), clock: SystemMonotonicClock(),
            allowed: { [weak self] in self?.mouseCommandsAllowed == true })
        controller.onVisibilityChange = { [weak self] visible in
            self?.wandReviewIndicator.setCreatingChat(visible)
        }
        return controller
    }()
    private lazy var wandNewChatService = WandNewChatService(
        allowed: { [weak self] in self?.mouseCommandsAllowed == true },
        status: wandChatCreationStatus,
        createCodex: { [weak self] in
            guard let self else { return false }
            if case .success = self.codexModeActionExecutor.perform(.newTask) { return true }
            return false
        })
    private let wandHeldKeys = WandHeldKeys()
    private let wandVirtualWheel = WandVirtualWheel()
    private var wandRejectedPayloadCount = 0
    /// Outlives a configuration reload, which rebuilds the HUDs. Never saved here.
    private var wandUsesNewColors = true
    private var wandTrailIntensity = 0
    private var wandMovable = true
    private var smoothHUDSelection = false
    private var wandNatureTrail = false
    private var wandHUDBackgrounds = false
    private var calmHUDScenes = false
    private var hudAnimations = true
    private var hudTransitions: Bool?
    private var vsCodeModeGestureClassifiers: [MouseSource: VSCodeModeGestureClassifier] = [:]
    private let vsCodeNavigationPreferences = VSCodeNavigationPreferences()
    private var stageWheelInFlight: [MouseSource: UUID] = [:]
    private let vsCodeStagePreviewModifier = VSCodeStagePreviewModifierState()
    private var vsCodeInitialPreviewSources = Set<MouseSource>()
    private lazy var vsCodeEyesBeginGate: VSCodeEyesBeginGate = {
        let lease = KarabinerCLIModeLease(leaseDuration: 3, variableName: VSCodeEyesBeginGate.variableName)
        let gate = VSCodeEyesBeginGate(lease: lease, scheduler: DispatchTickScheduler(),
            usesLegacyTap: { [weak self] in self?.vsCodeNavigationPreferences.hasTapNavigation == true },
            allowed: { [weak self] in self?.mouseCommandsAllowed == true })
        lease.onFailure = { [weak gate, log = self.log] error in
            log.notice("VS Code Eyes lease write failed: \(error)")
            gate?.leaseDidFail()
        }
        return gate
    }()
    private lazy var vsCodeEyesReceiptObserver = VSCodeEyesReceiptObserver(
        gate: vsCodeEyesBeginGate,
        allowed: { [weak self] in self?.mouseCommandsAllowed == true },
        onStatus: { [weak self] active in
            self?.log.notice("VS Code Eyes running-host receipts \(active ? "qualified" : "not qualified")")
        }, diagnostic: { [log = self.log] message in log.notice("VS Code Eyes proof: \(message)") }
    )
    private lazy var vsCodeStagePreviewPlay = VSCodeStagePreviewPlayController(
        allowed: { [weak self] source in
            guard let self, self.mouseCommandsAllowed,
                  NSWorkspace.shared.frontmostApplication?.bundleIdentifier == VSCodeCommandBridge.targetBundleIdentifier,
                  self.activeWheelControl(for: source) == .vsCodeStageRange,
                  self.isVSCodeStagePreviewNavigationActive(for: source) else { return false }
            return MouseSource.allCases.allSatisfy {
                $0 == source || self.activeWheelControl(for: $0) == nil
            }
        },
        canSend: { [weak self] in self?.vsCodeEyesReceiptObserver.supportsContinuousStagePreview == true },
        supportsFreshClicks: { [weak self] in self?.vsCodeEyesReceiptObserver.supportsContinuousStagePreviewClicks == true },
        send: { [weak self] packet, complete in
            guard let self else { complete(false); return }
            self.vsCodeCommandBridge.performStagePreviewPlay(packet) { [weak self] result in
                switch result {
                case .success:
                    if packet.action != .renew {
                        self?.log.notice("Better Git review Play \(packet.action.rawValue) requested from \(packet.source.displayName); id=\(packet.id); destination unconfirmed")
                    }
                    complete(true)
                case .failure(let error):
                    self?.log.notice("Better Git review Play \(packet.action.rawValue) failed: \(error.description)")
                    complete(false)
                }
            }
        }
    )
    private var defaultMapHintCoordinators: [MouseSource: DefaultMapHintCoordinator] = [:]
    private var sessionSecurityController: SessionSecurityController?
    // Only the axis of the first wheel frame reaches the temporary install check.
    // Never log key events, typed text, app identity or pointer location. — GPT-6.3 Astra
    private lazy var keyboardScroll = KeyboardScrollController { [gestureTrace] horizontal in
        guard let gestureTrace else { return }
        Task { @MainActor in
            gestureTrace.record(horizontal ? .scrollHorizontal : .scrollVertical, .sent)
        }
    }
    private let recordingInputNotice = RecordingInputNotice()
    private var userCommandReceiver: KarabinerUserCommandReceiver?
    private let floatingMouseLeaseWriter = FloatingMouseKarabinerLeaseWriter()
    private lazy var floatingMouseClutch = FloatingMouseClutchController(
        allowed: { [weak self] in self?.mouseCommandsAllowed == true && self?.selectedDevice != nil },
        writeExpiry: { [weak self] in self?.floatingMouseLeaseWriter.write($0) }
    )
    private var modeInputTransports: [MouseSource: KarabinerModeInputTransport] = [:]
    private var wheelChordMonitor: ScrollWheelChordMonitor?
    private var pendingSpaceDiagnostic: PendingSpaceDiagnostic?
    private var spaceDiagnosticGeneration: UInt64 = 0
    private var wakeRecoveryGate = WakeRecoveryGate()
    private lazy var magnetWheelActionSequencer = MagnetWheelActionSequencer(
        perform: { [weak self] request in
            self?.performSequencedMagnetAction(request)
        },
        inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true }
    )
    private var codexAdjustmentSources: [WheelChordControl: MouseSource] = [:]
    private lazy var codexModeActionExecutor = CodexModeActionExecutor(
        inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true },
        adjustmentFeedback: { [weak self] family, feedback in
            self?.showCodexAdjustmentFeedback(
                family == .speed ? .codexResponseSpeed : .codexReasoningEffort, feedback
            )
        }
    )
    private lazy var codexArchiveNotifications = CodexArchiveNotificationController(
        inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true }
    )
    private lazy var applicationShortcutDispatcher = ApplicationShortcutDispatcher(
        inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true }
    )
    private let wandVSCodeHistory = WandVSCodeHistory()
    private lazy var vsCodeCommandBridge = VSCodeCommandBridge(
        inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true }
    )
    private lazy var forwardNavigationActionExecutor = ForwardNavigationActionExecutor(
        inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true }
    )
    private let notificationCenterToggleVerifier = NotificationCenterToggleVerifier()
    private let stayLayoutRecovery = StayLayoutRecoveryController()
    private var stayRecoveryAuthorization: StayLayoutRecoveryController.Authorization?
    private lazy var organizeWindowsController: OrganizeWindowsController = {
        let spaces = ChromeSpaceRestorer()
        let controller = OrganizeWindowsController(
            operations: .init(
                capture: spaces.capture, move: spaces.move, membership: spaces.membership,
                destinationStillVisible: spaces.destinationStillVisible,
                restore: { [weak self] in
                    guard let self, self.mouseCommandsAllowed, self.permission.isTrusted else { return false }
                    let outcome = await self.stayLayoutRecovery.recover(isAllowed: { [weak self] in
                        await MainActor.run { self?.mouseCommandsAllowed == true && self?.permission.isTrusted == true }
                    })
                    guard !Task.isCancelled, self.mouseCommandsAllowed, self.permission.isTrusted else { return false }
                    self.checkStayRecoveryAuthorization()
                    switch outcome {
                    case .requested:
                        self.log.info("Stay recovery activation and restore accepted; individual window frames unverified")
                        return true
                    case .notConfirmed(let reason):
                        self.log.notice("Stay recovery unconfirmed: \(reason)")
                        return false
                    case .shortcutOnly(let reason):
                        self.log.info("Stay recovery retained ordinary shortcut: \(reason)")
                    }
                    switch self.modeUtilityActionExecutor.perform(.organizeWindows) {
                    case .success:
                        return true
                    case .failure(let error):
                        self.log.notice("Stay shortcut failed: \(String(describing: error))")
                        return false
                    }
                }
            ), inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true }
        )
        controller.onDiagnostic = { [weak self] message in
            self?.log.notice(message)
        }
        controller.onCompletion = { [weak self] source, success in
            guard let self, let coordinator = self.modePickerCoordinators[source] else { return }
            // Release the request latch on both success and failure, even if
            // feedback is no longer visible. The controller still serializes
            // both mice and cancels stale generations on exit/lock.
            coordinator.organizeWindowsRequestDidFinish()
            guard self.mouseCommandsAllowed else { return }
            StayRestoreNotification(succeeded: success).post()
            guard coordinator.isActive,
                  coordinator.page == .extraUtilities else { return }
            self.modeHUDPresenters[source]?.flashFeedback(ModeHUDFeedback(
                message: success ? "Stay restore requested" : "Organize Windows could not be performed",
                tone: success ? .informational : .notConfirmed
            ))
        }
        return controller
    }()
    private var screenshotInteractionWasActive = false
    private var wandVolumeSelected: Bool {
        mouseCommandsAllowed && modePickerCoordinators[.wand]?.isWandHome == true
            && wandPersistentController?.focusedCell == .wandYouTubeVolume && AXIsProcessTrusted()
    }
    private lazy var youtubeVolumeController: YouTubeVolumeController = {
        let controller = YouTubeVolumeController(inputAllowed: { [weak self] source in
            if source == .wand { return self?.wandVolumeSelected == true }
            return self?.mouseCommandsAllowed == true && self?.isDefaultWheelContext(source) == true
        }, hasActiveVolumeHold: { [weak self] source in
            self?.activeWheelControl(for: source) == .youtubeScrub
                && self?.wheelChordMonitor?.isYouTubeVolumeModifierActive(for: source) == true
        })
        controller.onDiagnostic = { [weak self] message in self?.log.notice(message) }
        controller.onCompletion = { [weak self] source, step, outcome in
            guard let self, self.mouseCommandsAllowed else { return }
            if source == .wand {
                guard self.wandVolumeSelected else { return }
                self.modeHUDPresenters[.wand]?.flashFeedback(outcome.wandFeedback)
                return
            }
            guard self.isDefaultWheelContext(source) else { return }
            switch outcome {
            case .confirmed(let player):
                let level = String(format: "%.0f", player.volumePercent)
                self.defaultMapHintCoordinators[source]?.flashActionFeedback(source: source,
                    feedback: ModeHUDFeedback(message: "YouTube Volume \(level)%", tone: .informational))
            case .notSent:
                self.flashWheelActionFeedback(step, outcome: .couldNotBeSent)
            case .unconfirmed:
                self.defaultMapHintCoordinators[source]?.flashActionFeedback(source: source,
                    feedback: ModeHUDFeedback(message: "YouTube Volume change not confirmed", tone: .notConfirmed))
            }
        }
        return controller
    }()
    private lazy var youtubePlaybackRequests: YouTubePlaybackRequests = {
        let requests = YouTubePlaybackRequests(center: .default())
        requests.onDisconnected = { [weak self] source in
            self?.explainBlockedAction(source,
                "Agent Flow Bridge isn’t connected to Chrome. Reconnect Chrome and try the YouTube control again.")
        }
        return requests
    }()
    private lazy var youtubeClickController: YouTubeClickController = {
        let controller = YouTubeClickController(
            inputAllowed: { [weak self] source in
                // A mouse may only do this outside a mode, where its wheel
                // button means YouTube. The wand asks through its own card,
                // which Chrome's page has too.
                self?.mouseCommandsAllowed == true && (source == .wand || self?.isDefaultWheelContext(source) == true)
            }, playback: youtubePlaybackRequests)
        controller.onAction = { [weak self] source, action, sent in
            self?.log.info("YouTube gesture \(sent ? "requested" : "rejected"): \(action.rawValue) from \(source.displayName)")
        }
        return controller
    }()
    private lazy var youtubeScrubHoldController = YouTubeScrubHoldController(
        inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true },
        beginSpeed: { [weak self] source in
            guard let self,
                  !source.isPhysicalAdapter || (self.isDefaultWheelContext(source)
                      && self.activeWheelControl(for: source) == .youtubeScrub),
                  self.chromeYouTubeSpeedHoldController.beginMomentaryHold(source: source) else { return false }
            self.defaultMapHintCoordinators[source]?.flashActionFeedback(
                source: source,
                feedback: ModeHUDFeedback(message: "2× speed requested", tone: .informational)
            )
            return true
        },
        endSpeed: { [weak self] source in
            self?.chromeYouTubeSpeedHoldController.cancel(source: source)
        },
        onLock: { [weak self] source in
            self?.defaultMapHintCoordinators[source]?.flashActionFeedback(
                source: source,
                feedback: ModeHUDFeedback(message: "2× lock requested", tone: .informational)
            )
        }
    )
    private lazy var chromeYouTubeSpeedHoldController: ChromeYouTubeSpeedHoldController = {
        let controller = ChromeYouTubeSpeedHoldController(
            playback: youtubePlaybackRequests,
            inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true }
        )
        controller.onStickyLockChange = { [weak self] source, locked in
            self?.modeHUDPresenters[source]?.flashFeedback(ModeHUDFeedback(
                message: locked ? "2× lock requested" : "1× speed requested",
                tone: .informational
            ))
        }
        return controller
    }()
    private lazy var selectedAreaScreenshotController: SelectedAreaScreenshotController = {
        let controller = SelectedAreaScreenshotController(
            inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true }
        )
        controller.onStateChange = { [weak self] in
            self?.handleScreenshotStateChange()
        }
        controller.onAsynchronousResult = { [weak self] source, result in
            self?.handleScreenshotTriggerResult(result, source: source)
        }
        controller.onScreenshotReady = { [weak self] source, result in
            switch result {
            case .success(let url):
                self?.log.info("selected-area screenshot ready from \(url.lastPathComponent)")
            case .failure(let error):
                self?.log.notice("selected-area screenshot preparation failed: \(error.localizedDescription)")
                self?.explainBlockedAction(source, error.localizedDescription)
            }
        }
        controller.onCompletion = { [weak self] result in
            switch result {
            case .completed:
                self?.log.info("native selected-area screenshot interaction completed")
            case .cancelled:
                self?.log.info("selected-area screenshot selection cancelled")
            case .failed(let message):
                self?.log.notice("selected-area screenshot failed: \(message)")
            }
        }
        return controller
    }()

    private func handleScreenshotStateChange() {
        let isActive = selectedAreaScreenshotController.isCapturing
        defaultMapHintCoordinators.values.forEach { $0.refresh() }
        if screenshotInteractionWasActive, !isActive {
            modeHUDPresenters.values.forEach { $0.recoverAfterScreenshot() } // Keep visible HUD windows stable; repair only panels stranded by the native overlay, after it settles.
        }
        screenshotInteractionWasActive = isActive
        modePickerCoordinators[.wand]?.refreshWandHome()
        wandPersistentController?.refreshContext(screenshotActive:isActive)
    }
    private lazy var modeUtilityActionExecutor = ModeUtilityActionExecutor(
        playback: youtubePlaybackRequests,
        inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true },
        typeStoredPassword: { [weak self] in
            self?.keysModeActionExecutor.performStoredPassword() ?? .failure(.inputBlocked)
        }
    )
    private lazy var claudeModeActionExecutor = ClaudeModeActionExecutor(
        shortcutDispatcher: applicationShortcutDispatcher,
        inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true }
    )
    private lazy var keysModeActionExecutor = KeysModeActionExecutor(
        inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true }
    )
    private var suspendedDefaultMapSources: Set<MouseSource> = []
    private var macroKeyTransport: ICUEMacroKeyTransport?
    private var corsairRecoveryMonitor: ICUEDeviceRecoveryMonitor?
    private var deviceRefreshGeneration: UInt64 = 0

    private var selectedDevice: ICUEDevice?
    private let voiceSnapServer = VoiceSnapServer()
    private var shouldMaintainICUESession = false
    private var sessionReconnectGeneration: UInt64 = 0
    private var sessionReconnectAttempt = 0

    override init() {
        let sink = CompositeLogSink([OSLogSink(), StandardErrorLogSink(minimumLevel: .info)])
        self.logSink = sink
        self.log = Log(category: "app", sink: sink)
        super.init()
    }

    // MARK: - Lifecycle

    func applicationWillFinishLaunching(_ notification: Notification) {
        startSessionSecurityBoundary()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Only the normal settings window activates. HUDPanel still refuses
        // key/main status and retains its nonactivating panel style.
        NSApp.setActivationPolicy(.regular)
        NSApp.unhideWithoutActivation() // Launching the LSUIElement with `open -j` left Agentic Mouse running while macOS suppressed every fully rendered HUD window. Unhide without activation so a background install cannot strand an invisible runtime or steal focus. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)

        // Take AppKit's supported process-lifetime automatic-termination
        // opt-out as soon as did-finish begins. The signed login helper is the
        // recovery layer, but there is no reason to leave a launch-time gap.
        runtimeRetention.retain()
        WandHUDTiming.installIfRequested {
            let log = DiagnosticLog(url: FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Logs/Agentic Mouse/wand-hud.log"), maximumBytes: 512 * 1024)
            let writer = DispatchQueue(label: "com.ethan.agentic-mouse.hud-timing", qos: .utility)
            let available = DispatchSemaphore(value: 1)
            return { line in
                // Drop a summary rather than ever queue behind a slow disk.
                guard available.wait(timeout: .now()) == .success else { return }
                writer.async {
                    log.append(line)
                    available.signal()
                }
            }
        }
        installTerminationHandlers()
        installWorkspaceObservers()
        sessionSecurityController?.confirmActiveSessionAfterLaunch()
        if !voiceSnapServer.start(allowed: { [weak self] in self?.mouseCommandsAllowed == true }) {
            log.notice("Voice window snapping is unavailable")
        }
        loadConfiguration()
        launchAtLoginState = launchAtLoginController.ensureRegistered(
            revision: runtimeSupervisorRevision(),
            log: log,
            onStatusChange: { [weak self] state in
                guard let self else { return }
                self.launchAtLoginState = state
                self.refreshStatus()
            }
        )

        rebuildHUDPresenters()
        statusItem = StatusItemController()
        statusItem?.onQuit = { [weak self] in self?.quit() }
        updater = AppUpdater(mayInstall: { [weak self] in
            guard let self, self.updateWorkIsIdle else { return false }
            let flowReady = await AgentFlowUpdateReadiness.check()
            return flowReady && self.updateWorkIsIdle
        }, prepare: { [weak self] in await self?.prepareForUpdate() ?? false },
            restore: { [weak self] in self?.restoreAfterUpdateAbort() })
        updater?.onChange = { [weak self] in self?.refreshUpdateMenu() }
        statusItem?.onCheckForUpdates = { [weak self] in self?.updater?.checkForUpdates() }
        statusItem?.onToggleAutomaticChecks = { [weak self] in self?.updater?.toggleAutomaticChecks() }
        statusItem?.onToggleAutomaticDownloads = { [weak self] in self?.updater?.toggleAutomaticDownloads() }
        refreshUpdateMenu()
        statusItem?.onReloadConfiguration = { [weak self] in self?.reload() }
        statusItem?.onToggleMode = { [weak self] in self?.toggleMode() }
        statusItem?.onSetKeysPassword = { [weak self] in self?.promptToStoreKeysPassword() }
        statusItem?.onClearKeysPassword = { [weak self] in self?.confirmClearKeysPassword() }
        statusItem?.onOpenApplication = { [weak self] in self?.controlWindow.openWindow() }
        configureControlWindow()

        startDefaultMapHint()
        startRazerLighting()
        startModePicker()
        startWheelChordMonitor()
        startKarabinerUserCommands()
        vsCodeEyesReceiptObserver.start()
        floatingMouseClutch.start()
        startICUE()
        startMultiTap()
        startFocusMonitoring()
        startRuntimeHealthMonitor()
        codexArchiveNotifications.start()
        log.info("Accessibility trusted: \(permission.isTrusted)")
        refreshStatus()
        // Preserve foreground Finder launches; background starts and supervisor
        // recovery must settle as menu-bar support without a Dock slot. — GPT-6.1 Sol
        if NSApp.isActive {
            controlWindow.openWindow()
        } else {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    // Ethan: the app "keeps coming to front". AppKit also sends reopen events
    // for background `open -g` requests. Unlike a native Dock/Finder selection,
    // those arrive while inactive; never promote them into Settings activation.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        let senderPID = NSAppleEventManager.shared().currentAppleEvent?
            .attributeDescriptor(forKeyword: AEKeyword(keySenderPIDAttr))?.int32Value ?? 0
        guard sender.isActive else {
            log.info("ignored background settings reopen (sender PID \(senderPID))")
            return false
        }
        log.info("settings opened by foreground reopen (sender PID \(senderPID))")
        controlWindow.openWindow()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationDidHide(_ notification: Notification) {
        controlWindow.restoreLegendsAfterHide()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if intentionalQuitDisarmed || updatePrepared || AgenticMouseTerminationPolicy.isHandlingSystemQuit {
            return .terminateNow
        }
        quit()
        return .terminateCancel
    }

    private func configureControlWindow() {
        controlState.onLegend = { [weak self] source in
            guard let self, self.mouseCommandsAllowed else { return }
            self.defaultMapHintCoordinators[source]?.handleToggle(source: source)
            self.refreshStatus()
        }
        controlState.onExitMode = { [weak self] source in
            self?.modePickerCoordinators[source]?.exit(reason: .userRequested)
            self?.multiTapCoordinators[source]?.exit(reason: .userRequested)
            self?.refreshStatus()
        }
        controlState.onSetPassword = { [weak self] in self?.promptToStoreKeysPassword() }
        controlState.onClearPassword = { [weak self] in self?.confirmClearKeysPassword() }
        controlState.onSetKeyboardScroll = { [weak self] options in
            self?.keyboardScroll.save(options)
            self?.refreshStatus()
        }
        controlState.onSetVSCodeTapNavigation = { [weak self] enabled in
            guard let self else { return }
            // Ethan: single-tap navigation is an old, opt-in setting. A changed
            // preference never reclassifies an already captured physical hold.
            guard self.vsCodeNavigationPreferences.hasTapNavigation != enabled else { return }
            self.vsCodeNavigationPreferences.hasTapNavigation = enabled
            // Requalify future presses only. A captured press owns its release.
            self.vsCodeEyesReceiptObserver.invalidate()
            self.vsCodeEyesReceiptObserver.refresh()
            self.refreshStatus()
        }
        controlState.onSetUpStayRecovery = { [weak self] in self?.setUpStayRecovery() }
        controlState.onReload = { [weak self] in self?.reload() }
        controlState.onCheckSetup = { [weak self] in
            guard let self else { return }
            if !self.isQuitInProgress && !self.updatePrepared && !self.launchAtLoginController.isChanging {
                self.launchAtLoginState = self.launchAtLoginController.currentStatus(previous: self.launchAtLoginState)
                self.refreshStatus()
            }
            self.refreshSetup(force: true)
        }
        controlState.onOpenKarabiner = {
            NSWorkspace.shared.open(URL(fileURLWithPath: "/Applications/Karabiner-Elements.app"))
        }
        controlState.onOpenICUE = {
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.corsair.cue.main") {
                NSWorkspace.shared.open(url)
            }
        }
        controlState.onOpenDriverSettings = {
            SMAppService.openSystemSettingsLoginItems()
        }
        controlState.onSelectProfile = { [weak self] name in self?.selectSetupProfile(name) }
        controlState.onInstallRules = { [weak self] in self?.reviewSetupRules() }
        controlState.onBeginButtonTest = { [weak self] source in
            guard let self, self.mouseCommandsAllowed, self.controlState.snapshot.setup.blockingIssue == nil,
                  source.isPhysicalAdapter, self.updateWorkIsIdle else { return }
            self.defaultMapHintCoordinators[source]?.cancel()
            self.controlState.beginButtonTest(source: source, at: ProcessInfo.processInfo.systemUptime)
            self.controlState.setupMessage = nil
        }
        controlState.onAccessibility = {
            if let url = URL(string: AccessibilityPermission.settingsURLString) { NSWorkspace.shared.open(url) }
        }
        controlState.onLoginItems = { SMAppService.openSystemSettingsLoginItems() }
        controlState.onSetLaunchAtLogin = { [weak self] enabled in
            guard let self, !self.isQuitInProgress, !self.updatePrepared,
                  !self.launchAtLoginController.isChanging else { return }
            self.launchAtLoginController.setLaunchAtLogin(enabled,
                revision: self.runtimeSupervisorRevision(), log: self.log) { [weak self] state in
                self?.launchAtLoginState = state
                self?.refreshStatus()
            }
            self.refreshStatus()
        }
        controlState.onRevealConfiguration = { [weak self] in
            guard let self else { return }
            let file = self.configurationURL
            let target = FileManager.default.fileExists(atPath: file.path) ? file : file.deletingLastPathComponent()
            if FileManager.default.fileExists(atPath: target.path) {
                NSWorkspace.shared.activateFileViewerSelecting([target])
            }
        }
        controlWindow.installApplicationMenu()
        refreshSetup(force: true)
        checkStayRecoveryAuthorization()
    }

    // A status read cannot prompt, restore or change displays. Setup is a
    // separate explicit user action, never a background permission request. — GPT-6.1 Sol
    private func checkStayRecoveryAuthorization(request: Bool = false) {
        guard !controlState.stayRecoverySetupBusy else { return }
        controlState.stayRecoverySetupBusy = true
        Task { [weak self] in
            guard let self else { return }
            self.stayRecoveryAuthorization = await self.stayLayoutRecovery.authorization(request: request)
            self.log.info("Stay recovery Automation status: \(self.stayRecoveryAuthorization?.rawValue ?? "unknown")")
            self.controlState.stayRecoverySetupBusy = false
            self.refreshStatus()
        }
    }

    private func setUpStayRecovery() {
        guard !controlState.stayRecoverySetupBusy else { return }
        switch stayRecoveryAuthorization {
        case .permission: checkStayRecoveryAuthorization(request: true)
        case .denied:
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation") {
                NSWorkspace.shared.open(url)
            }
        case .unavailable:
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.cordlessdog.Stay") {
                let options = NSWorkspace.OpenConfiguration()
                options.activates = false
                NSWorkspace.shared.openApplication(at: url, configuration: options) { [weak self] _, _ in
                    Task { @MainActor [weak self] in self?.checkStayRecoveryAuthorization() }
                }
            } else if let url = URL(string: "https://cordlessdog.com/stay/") { NSWorkspace.shared.open(url) }
        case .ready: break
        case .busy: checkStayRecoveryAuthorization()
        case nil: checkStayRecoveryAuthorization()
        }
    }

    private func refreshSetup(force: Bool = false) {
        guard !setupCheckInFlight, !controlState.setupBusy,
              force || ProcessInfo.processInfo.systemUptime - setupLastChecked >= 5 else { return }
        setupCheckInFlight = true
        setupQueue.async { [weak self] in
            let snapshot = KarabinerSetup.inspect()
            let corsairTransport = CorsairDevicePresence.neutralKeyboardIsPresent()
            let icueInstalled = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.corsair.cue.main") != nil
            DispatchQueue.main.async {
                guard let self else { return }
                self.setupCheckInFlight = false
                self.setupLastChecked = ProcessInfo.processInfo.systemUptime
                self.corsairButtonTransportReady = corsairTransport
                self.setupICUEInstalled = icueInstalled
                if !self.setupHasChecked, snapshot.blockingIssue != nil { self.controlState.setupVisible = true }
                self.setupHasChecked = true
                if snapshot != self.controlState.snapshot.setup {
                    self.controlState.setupTestSource = nil
                    self.controlState.setupTestPassed = nil
                    self.log.info("Karabiner setup status changed: \(String(describing: snapshot.connection))")
                }
                self.controlState.snapshot.setup = snapshot
                self.refreshStatus()
            }
        }
    }

    private func selectSetupProfile(_ name: String) {
        guard !controlState.setupBusy, updateWorkIsIdle else {
            controlState.setupMessage = "Release held buttons and exit any mouse mode, then try again."
            return
        }
        let alert = NSAlert()
        alert.messageText = "Select Karabiner profile?"
        alert.informativeText = "Use ‘\(name)’ for all Karabiner mappings. This does not add or change any rules."
        alert.addButton(withTitle: "Select profile")
        alert.addButton(withTitle: "Cancel")
        presentControlAlert(alert) { [weak self] response in
            guard let self, response == .alertFirstButtonReturn else { return }
            self.performSetupChange { try KarabinerSetup.selectProfile(name) }
        }
    }

    private func reviewSetupRules() {
        guard !controlState.setupBusy else { return }
        do {
            let plan = try KarabinerSetup.prepare()
            let alert = NSAlert()
            alert.messageText = "Add Agentic Mouse rules?"
            alert.informativeText = "Add the complete \(plan.ruleCount)-rule set to ‘\(plan.profile)’, replacing only its existing Agentic Mouse rules. Other mappings, devices and profiles stay unchanged. A backup is saved first."
            alert.addButton(withTitle: "Add rules")
            alert.addButton(withTitle: "Cancel")
            presentControlAlert(alert) { [weak self] response in
                guard let self, response == .alertFirstButtonReturn else { return }
                let backups = FileManager.default.homeDirectoryForCurrentUser
                    .appendingPathComponent("Library/Application Support/AgenticMouse/Setup Backups", isDirectory: true)
                self.performSetupChange {
                    _ = try KarabinerSetup.apply(plan, backupDirectory: backups, closeModes: {})
                }
            }
        } catch { controlState.setupMessage = error.localizedDescription }
    }

    /// Setup reuses the normal input-idle gate, then closes both coordinators before
    /// reloading rules. The write has no sleep, restart or synthetic input. — GPT-6.1 Sol
    private func performSetupChange(_ change: @escaping () throws -> Void) {
        guard !controlState.setupBusy, updateWorkIsIdle else {
            controlState.setupMessage = "Release held buttons and exit any mouse mode, then try again."
            return
        }
        let visible = defaultMapHintCoordinators.compactMap { $0.value.isShowingHint ? $0.key : nil }
        for source in MouseSource.allCases {
            modePickerCoordinators[source]?.exit(reason: .userRequested)
            multiTapCoordinators[source]?.exit(reason: .userRequested)
            defaultMapHintCoordinators[source]?.cancel()
        }
        setupConfigurationWriteInProgress = true
        keyboardScroll.stop()
        controlState.setupBusy = true
        controlState.setupTestSource = nil
        controlState.setupTestPassed = nil
        controlState.setupMessage = "Saving Karabiner settings…"
        setupQueue.async { [weak self] in
            let result = Result { try change() }
            DispatchQueue.main.async {
                guard let self else { return }
                self.setupConfigurationWriteInProgress = false
                self.controlState.setupBusy = false
                switch result {
                case .success:
                    self.controlState.setupMessage = "Karabiner settings saved. Test a side button next."
                    self.log.info("Karabiner setup change saved")
                case .failure(let error):
                    self.controlState.setupMessage = error.localizedDescription
                    self.log.notice("Karabiner setup change refused or failed")
                }
                if self.mouseCommandsAllowed {
                    for source in visible { self.defaultMapHintCoordinators[source]?.restoreAfterMode(source: source) }
                }
                self.refreshSetup(force: true)
                self.refreshStatus()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        sessionSecurityController?.stop()
        teardown()
        KarabinerVariableStream.finish()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    /// Runs on every exit path, including signals.
    private func teardown() {
        keyboardScroll.stop()
        vsCodeEyesReceiptObserver.stop()
        vsCodeEyesBeginGate.reset()
        voiceSnapServer.stop()
        wandNewChatService.stop()
        wandChatCreationStatus.reset()
        codexArchiveNotifications.stop()
        organizeWindowsController.cancel()
        shouldMaintainICUESession = false
        runtimeHealthMonitor?.stop()
        runtimeHealthMonitor = nil
        notificationCenterToggleVerifier.cancel()
        codexModeActionExecutor.cancelPendingActions()
        sessionReconnectGeneration &+= 1
        sessionReconnectAttempt = 0
        defaultMapHintCoordinators.values.forEach { $0.shutdown() }
        wandSelectionController?.reset(reason: .shuttingDown)
        wandPersistentController?.reset(reason: .shuttingDown)
        wandSelectionController = nil
        modePickerCoordinators.values.forEach { $0.shutdown() }
        wandVirtualWheel.clear()
        vsCodeModeGestureClassifiers.values.forEach { $0.cancel() }
        colorProofCoordinator?.shutdown()
        floatingMouseClutch.stop()
        userCommandReceiver?.stop()
        wheelChordMonitor?.stop()
        magnetWheelActionSequencer.cancelAll()
        WindowSnapController.shared.cancelAll()
        youtubeClickController.cancelAll()
        youtubePlaybackRequests.cancelAll()
        chromeYouTubeSpeedHoldController.cancelAll()
        pendingSpaceDiagnostic = nil
        spaceDiagnosticGeneration &+= 1
        selectedAreaScreenshotController.cancel()
        multiTapCoordinators.values.forEach { $0.shutdown() }
        modeInputTransports.values.forEach { $0.stop() }
        macroKeyTransport?.stop()
        corsairRecoveryMonitor?.stop()
        razerRecoveryMonitor?.stop()
        lightingCoordinator?.releaseEverything()
        razerLightingController?.release()
        deviceRefreshGeneration &+= 1
        focusMonitor?.stop()
        ICUESession.shared.disconnect()
        ICUESession.shared.onStateChange = nil
        ICUESession.shared.onDeviceConnectionChange = nil

        keypadHUDPresenters.values.forEach { $0.hide() }
        modeHUDPresenters.values.forEach { $0.hide() }
        keypadHUDPresenters.removeAll()
        multiTapCoordinators.removeAll()
        colorProofCoordinator = nil
        modePickerCoordinators.removeAll()
        vsCodeModeGestureClassifiers.removeAll()
        defaultMapHintCoordinators.removeAll()
        userCommandReceiver = nil
        wheelChordMonitor = nil
        modeInputTransports.removeAll()
        suspendedDefaultMapSources.removeAll()
        macroKeyTransport = nil
        corsairRecoveryMonitor = nil
        razerRecoveryMonitor = nil
        lightingCoordinator = nil
        razerLightingController = nil
        lightingController = nil
        targetResolvers.removeAll()
        focusMonitor = nil
        wheelChordLastProblem = nil
        karabinerReceiverLastProblem = nil
        selectedDevice = nil
        log.info("shutdown complete; mouse returned to iCUE")
    }

    private func installTerminationHandlers() {
        // A crash or a kill already restores everything (iCUE drops the client
        // and the OS tears down any tap), but a clean signal path means the
        // lighting layer is released immediately rather than a moment later.
        for signalNumber in [SIGINT, SIGTERM] {
            signal(signalNumber, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: signalNumber, queue: .main)
            source.setEventHandler { [weak self] in
                self?.sessionSecurityController?.stop()
                self?.teardown()
                KarabinerVariableStream.finish()
                exit(0)
            }
            source.resume()
            signalSources.append(source)
        }
    }

    private var signalSources: [DispatchSourceSignal] = []

    private var mouseCommandsAllowed: Bool {
        sessionSecurityController?.isUnlocked == true && !setupConfigurationWriteInProgress
    }

    private func startSessionSecurityBoundary() {
        _ = vsCodeEyesBeginGate
        let lease = KarabinerCLIModeLease(
            leaseDuration: 3,
            variableName: SessionSecurityController.variableName
        )
        let controller = SessionSecurityController(
            observer: WorkspaceSessionActivityObserver(),
            lease: lease,
            scheduler: DispatchTickScheduler(),
            log: Log(category: "session-security", sink: logSink)
        )
        controller.onLockdown = { [weak self] in self?.handleSessionLocked() }
        controller.onUnlock = { [weak self] in self?.handleSessionUnlocked() }
        lease.onFailure = { [weak controller] error in
            controller?.handleLeaseFailure(error)
        }
        sessionSecurityController = controller
        controller.start()
    }

    private func handleSessionLocked() {
        recordingInputNotice.reset()
        keyboardScroll.stop()
        vsCodeModeGestureClassifiers.values.forEach { $0.cancel() }
        vsCodeEyesReceiptObserver.invalidate()
        vsCodeEyesBeginGate.reset()
        wandNewChatService.reset()
        wandChatCreationStatus.reset()
        wandSelectionController?.reset(reason: .systemSleep)
        wandPersistentController?.reset(reason: .systemSleep)
        floatingMouseClutch.cancel(resetButton: true)
        codexArchiveNotifications.reset()
        codexModeActionExecutor.cancelPendingActions()
        wheelChordMonitor?.clearAll()
        magnetWheelActionSequencer.cancelAll()
        WindowSnapController.shared.cancelAll()
        youtubeClickController.cancelAll()
        youtubePlaybackRequests.cancelAll()
        chromeYouTubeSpeedHoldController.cancelAll()
        pendingSpaceDiagnostic = nil
        spaceDiagnosticGeneration &+= 1
        modePickerCoordinators.values.forEach { $0.handleSystemSleep() }
        colorProofCoordinator?.handleSystemSleep()
        multiTapCoordinators.values.forEach { $0.exit(reason: .shuttingDown) }
        defaultMapHintCoordinators.values.forEach { $0.shutdown() }
        selectedAreaScreenshotController.cancel()
        suspendedDefaultMapSources.removeAll()
        SessionLockHUDHider.hideAll(
            modeHUDs: modeHUDPresenters.values,
            keypadHUDs: keypadHUDPresenters.values
        )
        refreshStatus()
    }

    private func handleSessionUnlocked() {
        wandVSCodeHistory.contextDidChange()
        recordingInputNotice.reset()
        vsCodeEyesReceiptObserver.refresh()
        // Never restore a mode, page, legend, selection, or pending text after
        // authentication. A fresh short lease enables only the ordinary map.
        refreshStatus()
    }

    private func installWorkspaceObservers() {
        let center = NSWorkspace.shared.notificationCenter
        appIconProvider.rememberForSwitcher(NSWorkspace.shared.frontmostApplication)
        center.addObserver(self, selector: #selector(workspaceAppActivated(_:)),
                           name: NSWorkspace.didActivateApplicationNotification, object: nil)
        center.addObserver(
            self,
            selector: #selector(systemWillSleep),
            name: NSWorkspace.willSleepNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(systemWillSleep),
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )
        for name in Self.wakeNotifications {
            center.addObserver(
                self,
                selector: #selector(systemDidWake),
                name: name,
                object: nil
            )
        }
        center.addObserver(
            self,
            selector: #selector(activeSpaceDidChange),
            name: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil
        )
    }

    @objc private func systemWillSleep(_ notification: Notification) {
        wandNewChatService.reset()
        wandChatCreationStatus.reset()
        wandSelectionController?.reset(reason: .systemSleep)
        wandPersistentController?.reset(reason: .systemSleep)
        codexModeActionExecutor.cancelPendingActions()
        wheelChordMonitor?.clearAll()
        magnetWheelActionSequencer.cancelAll()
        WindowSnapController.shared.cancelAll()
        youtubeClickController.cancelAll()
        youtubePlaybackRequests.cancelAll()
        chromeYouTubeSpeedHoldController.cancelAll()
        notificationCenterToggleVerifier.cancel()
        pendingSpaceDiagnostic = nil
        spaceDiagnosticGeneration &+= 1
        selectedAreaScreenshotController.cancel()
        modePickerCoordinators.values.forEach { $0.handleSystemSleep() }
        colorProofCoordinator?.handleSystemSleep()
        multiTapCoordinators.values.forEach { $0.exit(reason: .shuttingDown) }
        lightingCoordinator?.releaseEverything()
        razerRecoveryMonitor?.stop()
        razerLightingController?.release()
        refreshStatus()
    }

    @objc private func systemDidWake(_ notification: Notification) {
        gestureTrace?.expireIfNeeded()
        let now = ProcessInfo.processInfo.systemUptime
        guard wakeRecoveryGate.shouldRecover(at: now) else {
            log.debug("coalesced duplicate screen/system wake recovery")
            return
        }
        if ICUESession.shared.state.isUsable, selectedDevice != nil {
            lightingCoordinator?.handleSessionRestored()
        }
        let razerPresent = RazerVendorUSBTransport.exactDeviceIsPresent()
        let razerRecovered = razerPresent && (razerLightingController?.restoreIdle() == true)
        razerRecoveryMonitor?.synchronize(
            present: razerPresent,
            recovered: razerRecovered
        )
        razerRecoveryMonitor?.start()
        refreshStatus()
    }

    @objc private func activeSpaceDidChange(_ notification: Notification) {
        guard let pending = pendingSpaceDiagnostic else { return }
        pendingSpaceDiagnostic = nil
        let elapsedMilliseconds = max(
            0,
            Int((ProcessInfo.processInfo.systemUptime - pending.sentAt) * 1_000)
        )
        let message = "\(pending.actionTitle) observed · \(pending.detentCount) "
            + "\(Self.ratchetNoun(pending.detentCount).lowercased()) · "
            + "\(elapsedMilliseconds) ms"
        log.info("wheel diagnostic: \(pending.source.displayName): \(message)")
        guard modePickerCoordinators[pending.source]?.isActive == true else { return }
        modeHUDPresenters[pending.source]?.flashFeedback(
            ModeHUDFeedback(message: message, tone: .confirmed)
        )
    }

    // MARK: - Configuration

    private func loadConfiguration() {
        let result = ConfigurationLoader.loadResult(log: log)
        configuration = result.configuration
        configurationURL = result.sourceURL
        configurationWarnings = result.warnings
        result.warnings.forEach { log.notice($0) }
    }

    private func reload() {
        log.info("reloading configuration")
        teardown()
        loadConfiguration()
        rebuildHUDPresenters()
        startDefaultMapHint()
        startRazerLighting()
        startModePicker()
        startWheelChordMonitor()
        startKarabinerUserCommands()
        vsCodeEyesReceiptObserver.start()
        startICUE()
        startMultiTap()
        startFocusMonitoring()
        startRuntimeHealthMonitor()
        codexArchiveNotifications.start()
        refreshStatus()
    }

    private func rebuildHUDPresenters() {
        keypadHUDPresenters.values.forEach { $0.hide() }
        modeHUDPresenters.values.forEach { $0.hide() }
        keypadHUDPresenters = Dictionary(
            uniqueKeysWithValues: MouseSource.allCases.map { source in
                (source, AppKitHUDPresenter(source: source, configuration: configuration.hud))
            }
        )
        modeHUDPresenters = Dictionary(
            uniqueKeysWithValues: (MouseSource.allCases + [.wand]).map { source in
                (
                    source,
                    AppKitModeHUDPresenter(
                        source: source,
                        configuration: configuration.hud,
                        appIconProvider: appIconProvider
                    )
                )
            }
        )
        for (source,presenter) in modeHUDPresenters {
            presenter.onCloseRequested = { [weak self] in self?.dismissHUD(source:source) }
        }
        for (source,presenter) in keypadHUDPresenters {
            presenter.onCloseRequested = { [weak self] in self?.dismissHUD(source:source) }
        }
        modeHUDPresenters[.wand]?.setWandUsesNewColors(wandUsesNewColors)
        modeHUDPresenters[.wand]?.setWandTrailIntensity(wandTrailIntensity)
        modeHUDPresenters[.wand]?.setWandMovable(wandMovable)
        modeHUDPresenters[.wand]?.setSmoothHUDSelection(smoothHUDSelection)
        modeHUDPresenters[.wand]?.setWandNatureTrail(wandNatureTrail)
        modeHUDPresenters[.wand]?.setWandHUDBackgrounds(wandHUDBackgrounds)
        modeHUDPresenters[.wand]?.setCalmHUDScenes(calmHUDScenes)
        modeHUDPresenters[.wand]?.setWandAnimations(hudAnimations, transitions: hudTransitions)
    }

    /// The Wand Receiver's Debug switch is the one saved setting. It tells this
    /// app when the switch changes and before the HUD opens. — Claude Opus 5.6
    private func setWandUsesNewColors(_ isOn: Bool) {
        guard isOn != wandUsesNewColors else { return }
        wandUsesNewColors = isOn
        modeHUDPresenters[.wand]?.setWandUsesNewColors(isOn)
        log.info("Wand HUD colours: \(isOn ? "new" : "previous")")
    }

    private func dismissHUD(source:MouseSource) {
        if source == .wand {wandPersistentController?.reset(reason:.userRequested);wandSelectionController?.reset()}
        modePickerCoordinators[source]?.exit(reason:.userRequested)
        multiTapCoordinators[source]?.exit(reason:.userRequested)
        defaultMapHintCoordinators[source]?.cancel()
        modeHUDPresenters[source]?.hide()
        keypadHUDPresenters[source]?.hide()
    }

    // Only idle native input may release the supervisor for a Sparkle update.
    // Persistent Default legends are presentation, not an active input mode.
    private var updateWorkIsIdle: Bool {
        mouseCommandsAllowed && !isQuitInProgress && !launchAtLoginController.isChanging
            && controlWindow.window?.attachedSheet == nil
            && !modePickerCoordinators.values.contains(where: { $0.isActive })
            && !multiTapCoordinators.values.contains(where: { $0.isActive })
            && colorProofCoordinator?.isActive != true
            && !MouseSource.allCases.contains(where: { wheelChordMonitor?.activeControl(for: $0) != nil })
            && !wandHeldKeys.isSwitchAppHeld
            && selectedAreaScreenshotController.presentationState == .idle
    }

    private func prepareForUpdate() async -> Bool {
        guard updateWorkIsIdle else { return false }
        let saved = defaultMapHintCoordinators.compactMap { source, coordinator in
            coordinator.isShowingHint ? source.rawValue : nil
        }
        let disarmed: Bool = await withCheckedContinuation { continuation in
            launchAtLoginController.disarm(.update, log: log) { result in
                if case .success = result { continuation.resume(returning: true) }
                else { continuation.resume(returning: false) }
            }
        }
        guard disarmed else { return false }
        updatePrepared = true
        keyboardScroll.stop()
        UserDefaults.standard.set(saved, forKey: Self.updateLegendsKey)
        return true
    }

    private func restoreAfterUpdateAbort() {
        guard updatePrepared else { return }
        updatePrepared = false
        UserDefaults.standard.removeObject(forKey: Self.updateLegendsKey)
        launchAtLoginState = launchAtLoginController.ensureRegistered(
            revision: runtimeSupervisorRevision(), log: log)
        refreshStatus()
    }

    private func refreshUpdateMenu() {
        statusItem?.updateUpdater(canCheck: updater?.canCheck ?? false,
            automaticChecks: updater?.automaticChecks ?? false,
            automaticDownloads: updater?.automaticDownloads ?? false)
    }

    private func quit() {
        guard !isQuitInProgress, !launchAtLoginController.isChanging else { return }
        isQuitInProgress = true
        launchAtLoginState = "disarming for Quit"
        refreshStatus()
        launchAtLoginController.disarm(.quit, log: log) { [weak self] result in
            guard let self else { return }
            self.isQuitInProgress = false
            switch result {
            case .success:
                self.intentionalQuitDisarmed = true
                self.sessionSecurityController?.stop()
                self.teardown()
                NSApp.terminate(nil)
            case .failure:
                self.launchAtLoginState = "Quit cancelled — recovery was not safely disarmed"
                if !self.configurationWarnings.contains(where: { $0.hasPrefix("Quit cancelled:") }) {
                    self.configurationWarnings.append(
                        "Quit cancelled: Agentic Mouse could not safely disable runtime self-recovery"
                    )
                }
                self.refreshStatus()
            }
        }
    }

    private func runtimeSupervisorRevision() -> String {
        let version = Bundle.main.object(
            forInfoDictionaryKey: "CFBundleShortVersionString"
        ) as? String ?? "unknown"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
            ?? "unknown"
        return "\(version)-\(build)-\(Bundle.main.bundleURL.resolvingSymlinksInPath().path)"
    }

    // MARK: - iCUE

    private func startICUE() {
        guard configuration.lighting.enabled || configuration.multiTap.enabled else {
            shouldMaintainICUESession = false
            return
        }
        shouldMaintainICUESession = true

        let session = ICUESession.shared
        session.configure(log: Log(category: "icue", sink: logSink))

        let searchPaths = configuration.lighting.sdkSearchPaths
            + ICUESession.defaultLibrarySearchPaths(bundlePath: Bundle.main.bundlePath)

        guard case .success = session.loadLibrary(searchPaths: searchPaths) else {
            log.notice("iCUE SDK not found. Lighting and multi-tap are unavailable; see docs/SETUP.md.")
            return
        }

        session.onStateChange = { [weak self] state in
            self?.handleSessionState(state)
        }
        session.onDeviceConnectionChange = { [weak self] identifier, connected in
            self?.handleDeviceConnectionChange(identifier: identifier, connected: connected)
        }

        if case .failure(let error) = session.connect() {
            log.notice("iCUE connection start failed: \(error)")
            scheduleSessionReconnect()
        }

        if configuration.lighting.enabled {
            let controller = ICUELightingController(
                session: session,
                matcher: configuration.lighting.device,
                layerPriority: configuration.lighting.layerPriority,
                log: Log(category: "lighting", sink: logSink)
            )
            lightingController = controller

            let throttled = ThrottlingLightingController(
                wrapping: controller,
                minimumInterval: 1.0 / max(1, configuration.lighting.maximumWritesPerSecond)
            )
            lightingCoordinator = LightingCoordinator(
                controller: throttled,
                modeStyle: configuration.lighting.modeIndicatorStyle,
                idleColor: .white,
                clock: SystemMonotonicClock(),
                log: Log(category: "lighting", sink: logSink),
                pulseScheduler: DispatchTickScheduler(),
                deferredFlushScheduler: DispatchTickScheduler()
            )
            colorProofCoordinator?.refreshLightingAvailability()
        }
    }

    private func handleSessionState(_ state: ICUESessionState) {
        log.info("iCUE session \(state.explanation)")
        switch state {
        case .connected:
            sessionReconnectGeneration &+= 1
            sessionReconnectAttempt = 0
            // Device connection events belong to the app/session lifecycle,
            // not to a macro transport that cannot exist until a device has
            // already been selected. This is what makes wake-after-launch and
            // lighting-only configurations recover.
            if case .failure(let error) = ICUESession.shared.subscribeToEvents() {
                log.error("could not subscribe to iCUE device events: \(error); reconnecting the SDK session")
                // Without this subscription, a mouse that is asleep/absent at
                // connect has no event path that can ever bootstrap selection.
                // Fail the whole client session and let the bounded reconnect
                // lifecycle retry instead of pretending this is usable.
                ICUESession.shared.disconnectForRollbackSafety()
                refreshStatus()
                return
            }
            _ = lightingController?.refreshDevice()
            _ = refreshSelectedDevice()
            lightingCoordinator?.handleSessionRestored()
            colorProofCoordinator?.refreshLightingAvailability()
            // Deliberately does *not* re-enter multi-tap mode: a reconnect must
            // never silently put the mouse back into a modal state the user did
            // not ask for.
            restartMacroKeyTransport()
            startCorsairRecoveryMonitor()
        case .connectionLost, .closed, .connectionRefused, .timedOut:
            // Invalidate the transport's local SDK ownership first. Coordinator
            // teardown must not try to unconfigure/release through a session
            // that has already gone terminal.
            macroKeyTransport?.handleSessionLoss()
            multiTapCoordinators[.corsair]?.handleSessionLost()
            lightingCoordinator?.handleSessionLost()
            colorProofCoordinator?.handleLightingUnavailable(.corsair)
            floatingMouseClutch.cancel(resetButton: true)
            modePickerCoordinators[.corsair]?.handleDeviceLost(.corsair)
            defaultMapHintCoordinators[.corsair]?.cancel()
            corsairRecoveryMonitor?.stop()
            corsairRecoveryMonitor = nil
            selectedDevice = nil
            scheduleSessionReconnect()
        case .connecting:
            break
        }
        refreshStatus()
    }

    /// Re-establishes a session after connection loss or a rollback fail-safe
    /// disconnect. Reconnect never re-enters multi-tap mode; it only rebuilds
    /// the normal ready state once iCUE reports `.connected` again.
    private func scheduleSessionReconnect() {
        guard shouldMaintainICUESession else { return }
        sessionReconnectGeneration &+= 1
        let generation = sessionReconnectGeneration
        let exponent = min(sessionReconnectAttempt, 6)
        let delay = min(30.0, 0.5 * pow(2.0, Double(exponent)))
        sessionReconnectAttempt += 1

        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard let self,
                  self.shouldMaintainICUESession,
                  generation == self.sessionReconnectGeneration,
                  !ICUESession.shared.state.isUsable
            else { return }

            if case .failure(let error) = ICUESession.shared.connect() {
                self.log.notice("iCUE reconnect failed: \(error)")
                self.scheduleSessionReconnect()
            }
        }
    }

    private func handleDeviceConnectionChange(identifier: String, connected: Bool) {
        deviceRefreshGeneration &+= 1
        let generation = deviceRefreshGeneration
        let previousIdentifier = selectedDevice?.identifier

        // Every disconnect event is authoritative even if enumeration is
        // stale. Always exclude that id: a delayed disconnect for old device A
        // must not make the current replacement B ambiguous with stale A.
        let excluded: Set<String> = connected ? [] : [identifier]
        _ = refreshSelectedDevice(excluding: excluded)
        _ = lightingController?.refreshDevice(excluding: excluded)

        let currentIdentifier = selectedDevice?.identifier
        if connected, currentIdentifier == nil {
            scheduleOneDeviceRefreshRetry(generation: generation)
        }
        if connected, currentIdentifier != nil {
            // Refresh even when the identifier is unchanged. The lighting
            // controller may have forgotten that same device after a transient
            // CE_DeviceNotFound write.
            lightingCoordinator?.handleSessionRestored()
            if currentIdentifier == previousIdentifier,
               macroKeyTransport?.isRunning != true {
                restartMacroKeyTransport(excluding: excluded)
            }
            refreshStatus()
        }

        guard currentIdentifier != previousIdentifier else { return }

        if previousIdentifier != nil {
            log.notice("the selected Scimitar changed or disconnected")
            // Mark the transport's SDK state dead before the coordinator exits;
            // otherwise teardown would try to unconfigure a device that has
            // already disappeared and unnecessarily trigger a safety session
            // disconnect.
            macroKeyTransport?.handleSessionLoss()
            multiTapCoordinators[.corsair]?.handleDeviceLost()
            colorProofCoordinator?.handleDeviceLost(.corsair)
            floatingMouseClutch.cancel(resetButton: true)
            modePickerCoordinators[.corsair]?.handleDeviceLost(.corsair)
            defaultMapHintCoordinators[.corsair]?.cancel()
        }

        if currentIdentifier != nil {
            lightingCoordinator?.handleSessionRestored()
        } else {
            lightingCoordinator?.handleSessionLost()
        }
        if macroKeyTransport?.isRunning != true || previousIdentifier != currentIdentifier {
            restartMacroKeyTransport(excluding: excluded)
        }
        corsairRecoveryMonitor?.synchronize(currentCorsairPresence())
        refreshStatus()
    }

    /// Uses read-only device enumeration as a fallback for the Slipstream
    /// receiver re-plug path where iCUE occasionally omits its device callback.
    /// Stable polls are no-ops; only a real transition reasserts idle white or
    /// rebuilds the input transport.
    private func startCorsairRecoveryMonitor() {
        corsairRecoveryMonitor?.stop()
        let monitor = ICUEDeviceRecoveryMonitor(
            initialSnapshot: currentCorsairPresence(),
            scheduler: DispatchTickScheduler(),
            probe: { [weak self] in self?.probeCorsairPresence() ?? .absent },
            onTransition: { [weak self] transition in
                self?.handlePolledCorsairTransition(transition)
            }
        )
        monitor.start()
        corsairRecoveryMonitor = monitor
    }

    private func currentCorsairPresence() -> ICUEDevicePresenceSnapshot {
        ICUEDevicePresenceSnapshot(
            identifier: selectedDevice?.identifier,
            lightingAvailable: lightingController?.isAvailable == true
        )
    }

    private func probeCorsairPresence() -> ICUEDevicePresenceSnapshot {
        guard ICUESession.shared.state.isUsable else { return .absent }
        _ = refreshSelectedDevice()
        _ = lightingController?.refreshDevice()
        return currentCorsairPresence()
    }

    private func handlePolledCorsairTransition(_ transition: ICUEDevicePresenceTransition) {
        switch transition {
        case .lost:
            log.notice("Slipstream recovery monitor observed the Scimitar disconnect")
            macroKeyTransport?.handleSessionLoss()
            multiTapCoordinators[.corsair]?.handleDeviceLost()
            colorProofCoordinator?.handleDeviceLost(.corsair)
            floatingMouseClutch.cancel(resetButton: true)
            modePickerCoordinators[.corsair]?.handleDeviceLost(.corsair)
            defaultMapHintCoordinators[.corsair]?.cancel()
            lightingCoordinator?.handleSessionLost()

        case .lightingUnavailable:
            log.notice("Slipstream recovery monitor observed unavailable Scimitar lighting")
            colorProofCoordinator?.handleLightingUnavailable(.corsair)
            lightingCoordinator?.handleSessionLost()

        case .recovered, .replaced:
            log.info("Slipstream recovery monitor restored the Scimitar")
            lightingCoordinator?.handleSessionRestored()
            colorProofCoordinator?.refreshLightingAvailability()
            restartMacroKeyTransport()
        }
        refreshStatus()
    }

    @discardableResult
    private func refreshSelectedDevice(excluding excludedIdentifiers: Set<String> = []) -> DeviceSelectionResult {
        let selection = DeviceSelector.select(
            from: ICUESession.shared.devices(),
            excluding: excludedIdentifiers,
            using: configuration.lighting.device
        )
        selectedDevice = selection.device
        if selection.device == nil { log.notice(selection.explanation) }
        return selection
    }

    /// iCUE can deliver a connection event just before the device appears in
    /// enumeration. Retry once after a short delay; never spin indefinitely and
    /// never guess between multiple matching mice.
    private func scheduleOneDeviceRefreshRetry(generation: UInt64) {
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard let self,
                  generation == self.deviceRefreshGeneration,
                  self.selectedDevice == nil,
                  ICUESession.shared.state.isUsable
            else { return }

            let selection = self.refreshSelectedDevice()
            _ = self.lightingController?.refreshDevice()
            guard selection.device != nil else {
                self.refreshStatus()
                return
            }
            self.lightingCoordinator?.handleSessionRestored()
            self.restartMacroKeyTransport()
            self.refreshStatus()
        }
    }

    // MARK: - Reusable mode HUD

    private func startDefaultMapHint() {
        guard configuration.defaultMapHint.enabled else {
            log.info("default-map reminder is compiled but not enabled")
            return
        }
        for source in MouseSource.allCases {
            guard let hud = modeHUDPresenters[source] else { continue }
            defaultMapHintCoordinators[source] = DefaultMapHintCoordinator(
                hud: hud,
                dismissScheduler: DispatchTickScheduler(),
                log: Log(category: "default-map-hint-\(source.rawValue)", sink: logSink),
                source: source,
                isAvailable: { [weak self] in
                    guard let self else { return false }
                    // Ethan's "HUD with my mice unplugged": require physical
                    // presence, not a saved legend or lighting session alone.
                    switch source {
                    case .corsair: guard self.corsairHardwarePresent else { return false }
                    case .razer: guard self.razerRecoveryMonitor?.isPresent == true else { return false }
                    case .wand: break
                    }
                    let keypadOwnsSource = self.multiTapCoordinators[source]?.isActive == true
                    return self.colorProofCoordinator?.isActive != true
                        && self.modePickerCoordinators[source]?.isActive != true
                        && !keypadOwnsSource
                },
                screenshotActionState: { [weak self] in
                    self?.selectedAreaScreenshotController.presentationState ?? .idle
                },
                frontmostAppContext: { [weak self] in
                    self?.currentFrontmostAppModeContext()
                },
                youtubeVolumeModifierActive: { [weak self] in
                    self?.wheelChordMonitor?.isYouTubeForwardVolumeModifierActive(for: source) == true
                },
                displayDuration: configuration.defaultMapHint.displayDuration
            )
        }
    }

    // MARK: - Colour proof

    private func startRazerLighting() {
        razerRecoveryMonitor?.stop()
        let controller = RazerVendorLightingController(
            transport: RazerVendorUSBTransport(),
            idleColor: .white,
            // Equal device bytes look slightly pink beside the Scimitar.
            // Correct only the idle white point; mode colours keep their exact
            // proportions and use the strong full-scale mode output below.
            idleOutputColor: RGBColor(red: 124, green: 129, blue: 130),
            // Idle white is already calibrated above. Runtime mode colours use
            // full strength so modes are unmistakable on the physical mouse.
            brightnessScale: 1.00,
            log: Log(category: "razer-vendor", sink: logSink)
        )
        controller.onProblem = { [weak self] message in
            self?.modeHUDPresenters[.razer]?.flashProblem(message)
        }
        razerLightingController = controller
        let initiallyPresent = RazerVendorUSBTransport.exactDeviceIsPresent()
        let initiallyRecovered = controller.restoreIdle()
        let monitor = RazerDeviceRecoveryMonitor(
            initiallyPresent: initiallyPresent,
            initiallyRecovered: initiallyRecovered,
            scheduler: DispatchTickScheduler(),
            probePresence: { RazerVendorUSBTransport.exactDeviceIsPresent() },
            recover: { [weak controller] in controller?.restoreIdle() == true },
            onLost: { [weak self, weak controller] in
                self?.log.notice("Razer recovery monitor observed the Naga disconnect")
                controller?.handleDeviceLost()
                self?.colorProofCoordinator?.handleDeviceLost(.razer)
                self?.modePickerCoordinators[.razer]?.handleDeviceLost(.razer)
                self?.defaultMapHintCoordinators[.razer]?.cancel()
                self?.vsCodeModeGestureClassifiers[.razer]?.cancel()
                self?.wheelChordMonitor?.clear(source: .razer)
                self?.refreshStatus()
            },
            onRecovered: { [weak self] in
                self?.log.info("Razer recovery monitor restored idle white")
                self?.colorProofCoordinator?.refreshLightingAvailability()
                self?.refreshStatus()
            }
        )
        monitor.start()
        razerRecoveryMonitor = monitor
    }

    private func startColorProof() {
        guard configuration.colorProof.enabled else {
            log.info("colour proof is disabled in the configuration")
            return
        }
        guard let modeHUDPresenter = modeHUDPresenters[.corsair] else { return }

        let lease = KarabinerCLIModeLease(leaseDuration: configuration.colorProof.leaseDuration)
        let coordinator = ColorProofCoordinator(
            lease: lease,
            hud: modeHUDPresenter,
            clock: SystemMonotonicClock(),
            scheduler: DispatchTickScheduler(),
            log: Log(category: "colour-proof", sink: logSink),
            idleTimeout: configuration.colorProof.autoExitAfterIdle,
            absoluteTimeout: configuration.colorProof.absoluteTimeout,
            heartbeatInterval: configuration.colorProof.heartbeatInterval
        )
        coordinator.onColorChange = { [weak self] color in
            guard let self else { return [] }
            var targets: ModeLightingTargets = []
            if self.lightingCoordinator?.setColorProofColor(color) == true {
                targets.insert(.corsair)
            }
            if self.razerLightingController?.setColor(color) == true {
                targets.insert(.razer)
            }
            return targets
        }
        coordinator.onModeChange = { [weak self] active in
            guard let self else { return }
            if active {
                self.defaultMapHintCoordinators.values.forEach { $0.cancel() }
                self.multiTapCoordinators.values.forEach { $0.exit(reason: .userRequested) }
            }
            self.refreshStatus()
        }
        coordinator.onExit = { [weak self] _ in self?.refreshStatus() }
        lease.onFailure = { [weak coordinator] error in
            coordinator?.exit(reason: .leaseFailure("Karabiner variable update failed: \(error)"))
        }
        colorProofCoordinator = coordinator

    }

    // MARK: - Shared mode picker

    private func startModePicker() {
        for source in MouseSource.allCases + [.wand] {
            guard let hud = modeHUDPresenters[source] else { continue }
            // Only exact-device mice have Karabiner routing to unlock. The
            // wand coordinator is driven in-process and writes no variable.
            let karabinerLease: KarabinerCLIModeLease? = source.isPhysicalAdapter
                ? KarabinerCLIModeLease(
                    leaseDuration: configuration.colorProof.leaseDuration,
                    variableName: "agentic_mouse_mode_picker_\(source.rawValue)_expires_at"
                )
                : nil
            let lease: ColorProofLeaseControlling = karabinerLease ?? WandModeLease()
            let coordinator = ModePickerCoordinator(
                lease: lease,
                hud: hud,
                scheduler: DispatchTickScheduler(),
                log: Log(category: "mode-picker-\(source.rawValue)", sink: logSink),
                heartbeatInterval: configuration.colorProof.heartbeatInterval
            )
            let vsCodeGestures = VSCodeModeGestureClassifier(
                clock: SystemMonotonicClock(),
                scheduler: DispatchTickScheduler()
            )
            vsCodeModeGestureClassifiers[source] = vsCodeGestures
            vsCodeGestures.onStageHoldReadyChange = { [weak self, weak vsCodeGestures] ready in
                guard let self, let vsCodeGestures, self.mouseCommandsAllowed else { return }
                if let hold = vsCodeGestures.physicalHoldContext {
                    if ready, !self.matchesVSCodeNavigationScope(hold.press) { return }
                    if !vsCodeGestures.emitPhysicalCommand(ready ? .stageHoldReady : .stageHoldClear), ready {
                        vsCodeGestures.cancel()
                    }
                    return
                }
                guard !source.isPhysicalAdapter else { return }
                self.performVSCodeModeCommand(ready ? .stageHoldReady : .stageHoldClear, source: source)
            }
            vsCodeGestures.onStageRangeWheelReadyChange = { [weak self, weak vsCodeGestures] ready in
                // Never arm the shared Quartz wheel tap for the wand.
                guard let self, let vsCodeGestures, source.isPhysicalAdapter else { return }
                if ready {
                    guard self.mouseCommandsAllowed else { return }
                    guard let hold = vsCodeGestures.physicalHoldContext else { return }
                    guard vsCodeGestures.canDeliverPhysicalHold else { vsCodeGestures.cancel(); return }
                    guard self.matchesVSCodeNavigationScope(hold.press) else { return }
                    if hold.startsInEyes { self.vsCodeInitialPreviewSources.insert(source) }
                    else { self.vsCodeInitialPreviewSources.remove(source) }
                }
                self.wheelChordMonitor?.handle(
                    WheelChordCommand(
                        control: .vsCodeStageRange,
                        source: source,
                        phase: ready ? .press : .release
                    ),
                    inputTime: ProcessInfo.processInfo.systemUptime
                )
            }
            vsCodeGestures.onStageRangeNavigationChange = { [weak self] active in
                self?.performVSCodeStagePreviewMode(active, source: source)
            }
            coordinator.shouldRouteVSCodeCursorHistoryAsButton = { [weak self] requestedSource in
                self?.wheelChordMonitor?.activeControl(for: requestedSource) == .vsCodeStageRange
            }
            coordinator.onAppearanceChange = { [weak self] modeColor, actionColor in
                guard let self else { return [] }
                switch source {
                case .corsair:
                    return self.lightingCoordinator?.setModeAppearance(
                        modeColor: modeColor,
                        actionColor: actionColor
                    ) == true ? [.corsair] : []
                case .razer:
                    return self.razerLightingController?.setModeAppearance(
                        modeColor: modeColor,
                        actionColor: actionColor
                    ) == true ? [.razer] : []
                case .wand:
                    return [] // The wand owns no mouse lighting.
                }
            }
            coordinator.onModeChange = { [weak self] active in
                guard let self else { return }
                if source == .wand, !active { self.wandHeldKeys.release() }
                self.wheelChordMonitor?.clear(source: source)
                self.magnetWheelActionSequencer.cancel(source: source)
                WindowSnapController.shared.cancel(source: source)
                if active {
                    // A top-level mode button can be pressed while Better Git still owns
                    // a release-only hold. Close that transaction before the mode switch
                    // can reroute button-up, so selected files never keep their bombs.
                    // The wand never holds a Better Git transaction and must not
                    // clear the Corsair-tagged one it shares transport flags with.
                    if source.isPhysicalAdapter, vsCodeGestures.physicalHoldContext == nil,
                       self.currentFrontmostAppModeContext().target == .vsCode {
                        self.performVSCodeModeCommand(.stageHoldClear, source: source)
                    }
                    if vsCodeGestures.physicalHoldContext == nil || !vsCodeGestures.canDeliverPhysicalHold {
                        vsCodeGestures.cancel()
                    } else {
                        vsCodeGestures.cancelPendingPress()
                    }
                    if self.defaultMapHintCoordinators[source]?.suspendForMode() != nil {
                        self.suspendedDefaultMapSources.insert(source)
                    }
                    self.colorProofCoordinator?.exit(reason: .userRequested)
                    self.multiTapCoordinators[source]?.exit(reason: .userRequested)
                } else {
                    self.organizeWindowsController.cancel(source: source)
                    self.chromeYouTubeSpeedHoldController.cancel(source: source)
                    // An exit can be user-driven, but it can also be lock,
                    // sleep, device loss, or lease failure. Drop any bounded
                    // click still awaiting classification so a teardown can
                    // never emit a late Better Git command.
                    if vsCodeGestures.physicalHoldContext == nil || !vsCodeGestures.canDeliverPhysicalHold {
                        vsCodeGestures.cancel()
                    } else {
                        vsCodeGestures.cancelPendingPress()
                    }
                    self.multiTapCoordinators[source]?.exit(reason: .userRequested)
                    if self.mouseCommandsAllowed,
                       self.suspendedDefaultMapSources.remove(source) != nil {
                        self.defaultMapHintCoordinators[source]?.restoreAfterMode(source: source)
                    } else if !self.mouseCommandsAllowed {
                        self.suspendedDefaultMapSources.remove(source)
                    }
                }
                self.refreshStatus()
            }
            coordinator.onKeypadModeRequested = { [weak self] requestedSource in
                guard let self, requestedSource == source else { return false }
                if self.multiTapCoordinators[source]?.isActive == true { return true }
                return self.multiTapCoordinators[source]?.enter(source: source) == true
            }
            coordinator.onKeypadInput = { [weak self] requestedSource, cell, phase in
                guard requestedSource == source else { return }
                self?.modeInputTransports[source]?.deliver(source: source, cell: cell, phase: phase)
            }
            coordinator.resolveFrontmostApp = { [weak self] in
                self?.currentFrontmostAppModeContext() ?? FrontmostAppModeContext(
                    target: nil,
                    displayName: "No frontmost app",
                    bundleIdentifier: nil
                )
            }
            coordinator.resolveAppSpecificDefinition = { [weak self] target in
                self?.appSpecificDefinition(for: target) ?? target.definition
            }
            coordinator.resolveAppSelectorDefinition = { [weak self] in
                self?.appSelectorDefinition() ?? AppSpecificMode.selectorDefinition
            }
            coordinator.onReopenClosedTab = { [weak self] requestedSource, target in
                guard let self, requestedSource == source,
                      let coordinator = self.modePickerCoordinators[source],
                      coordinator.isActive, coordinator.page == .appSpecific,
                      coordinator.appSpecificTarget == target else { return false }
                let result: Result<Void, ApplicationShortcutDispatcher.DispatchError>
                switch target {
                case .codex:
                    result = self.codexModeActionExecutor.reopenClosedTab()
                case .chrome:
                    guard let shortcut = ChromeModeShortcutResolver.shortcut(for: .reopenClosedTab) else { return false }
                    result = self.applicationShortcutDispatcher.perform(
                        shortcut, targetBundleIdentifier: target.bundleIdentifier,
                        targetDisplayName: target.displayName
                    )
                default: return false
                }
                switch result {
                case .success: return true
                case .failure(let error):
                    self.modeHUDPresenters[source]?.flashProblem(error.description)
                    return false
                }
            }
            coordinator.onAppSpecificInput = { [weak self] requestedSource, target, cell, phase, inputTime in
                guard let self, requestedSource == source else { return false }
                let result: Result<Void, ApplicationShortcutDispatcher.DispatchError>
                switch target {
                case .codex:
                    guard phase == .press else { return true }
                    guard let action = CodexModeAction.action(for: cell) else { return false }
                    Log(category: "codex-actions", sink: self.logSink).notice("Codex mouse action \(action.rawValue), source \(source.rawValue), cell \(cell.rawValue)")
                    result = self.codexModeActionExecutor.perform(action, requestAllowed: { [weak self] in
                        guard let coordinator = self?.modePickerCoordinators[source] else { return false }
                        return coordinator.isActive && coordinator.page == .appSpecific
                            && coordinator.appSpecificTarget == .codex
                    }) { [weak self] feedback in
                        guard let self,
                              self.modePickerCoordinators[source]?.isActive == true,
                              self.modePickerCoordinators[source]?.page == .appSpecific,
                              self.modePickerCoordinators[source]?.appSpecificTarget == .codex
                        else { return }
                        let hudFeedback: ModeHUDFeedback
                        switch feedback {
                        case .checking(let message), .sentUnverified(let message):
                            hudFeedback = ModeHUDFeedback(message: message, tone: .informational)
                        case .confirmed(let message):
                            hudFeedback = ModeHUDFeedback(message: message, tone: .confirmed)
                        case .notConfirmed(let message):
                            hudFeedback = ModeHUDFeedback(message: message, tone: .notConfirmed)
                        }
                        self.modeHUDPresenters[source]?.flashFeedback(hudFeedback)
                    }
                case .chrome:
                    guard let action = ChromeModeAction.action(for: cell) else { return false }
                    switch action {
                    case .closeCurrentTab, .openDevTools, .reloadCurrentTab, .newTab,
                         .focusAddress, .reopenClosedTab, .findPage:
                        guard phase == .press else { return true }
                        guard let shortcut = ChromeModeShortcutResolver.shortcut(for: action) else {
                            return false
                        }
                        result = self.applicationShortcutDispatcher.perform(
                            shortcut,
                            targetBundleIdentifier: target.bundleIdentifier,
                            targetDisplayName: target.displayName
                        )
                    case .holdYouTubeDoubleSpeed:
                        // A Wand can pass through the wedge twice in one
                        // stroke. That is not a mouse double-click to lock 2×.
                        if source == .wand, phase == .press {
                            return self.chromeYouTubeSpeedHoldController.beginMomentaryHold(source: source)
                        }
                        return self.chromeYouTubeSpeedHoldController.handle(
                            source: source,
                            phase: phase
                        )
                    case .cycleTabsWithWheel:
                        return false
                    case .openWebsites:
                        return false
                    }
                case .vsCode:
                    guard let classifier = self.vsCodeModeGestureClassifiers[source] else {
                        return false
                    }
                    let preview = source.isPhysicalAdapter ? (handled: false, direction: nil as VSCodeStagePreviewDirection?)
                        : classifier.handleAdjacentPreviewChord(cell: cell, phase: phase)
                    if preview.handled {
                        if let direction = preview.direction {
                            self.performVSCodeStagePreviewPress(direction, source: source)
                        }
                        return true
                    }
                    guard let action = VSCodeModeAction.action(for: cell) else { return false }
                    if !source.isPhysicalAdapter, classifier.handleStageRangeNavigationChord(
                        action: action,
                        phase: phase
                    ) { return true }
                    if !source.isPhysicalAdapter, phase == .press, classifier.handleUndoChord(cell: cell, emit: { [weak self] command in
                        guard let self, self.mouseCommandsAllowed else { return }
                        self.performVSCodeModeCommand(command, source: source)
                    }) { return true }
                    if action == .nextChange || action == .previousChange {
                        // Physical mice already reached this same classifier
                        // through the typed exact-device navigation edge.
                        guard !source.isPhysicalAdapter else { return true }
                        classifier.handleNavigation(action: action, phase: phase, inputTime: inputTime) { [weak self] command in
                            guard let self, self.mouseCommandsAllowed else { return }
                            self.performVSCodeModeCommand(command, source: source)
                        }
                    } else if phase == .press {
                        classifier.handlePress(action: action) { [weak self] command in
                            self?.performVSCodeModeCommand(command, source: source)
                        }
                    }
                    return true
                case .terminal, .iTerm:
                    guard let action = TerminalModeAction.action(for: cell) else {
                        return false
                    }
                    guard phase == .press else { return true }
                    guard let shortcut = TerminalModeShortcutResolver.shortcut(for: action) else {
                        self.modeHUDPresenters[source]?.flashProblem(
                            "Could not resolve Interrupt terminal for the current keyboard layout"
                        )
                        return false
                    }
                    result = self.applicationShortcutDispatcher.perform(
                        shortcut,
                        targetBundleIdentifier: target.bundleIdentifier,
                        targetDisplayName: target.displayName
                    )
                case .iPhoneMirroring:
                    guard phase == .press else { return true }
                    guard let action = IPhoneMirroringModeAction.action(for: cell) else {
                        return false
                    }
                    guard let shortcut = IPhoneMirroringModeShortcutResolver.shortcut(
                        for: action
                    ) else {
                        self.modeHUDPresenters[source]?.flashProblem(
                            "Could not resolve Notifications for the current keyboard layout"
                        )
                        return false
                    }
                    let previousVisibility = self.notificationCenterToggleVerifier
                        .captureBeforeToggle()
                    result = self.applicationShortcutDispatcher.performForegroundHardwareShortcut(
                        shortcut,
                        targetBundleIdentifier: target.bundleIdentifier,
                        targetDisplayName: target.displayName
                    )
                    if case .success = result {
                        self.modeHUDPresenters[source]?.flashFeedback(ModeHUDFeedback(
                            message: "Checking Notification Centre…",
                            tone: .informational
                        ))
                        self.notificationCenterToggleVerifier.verifyToggle(
                            from: previousVisibility
                        ) { [weak self] outcome in
                            let feedback: ModeHUDFeedback
                            switch outcome {
                            case .opened:
                                feedback = ModeHUDFeedback(
                                    message: "Notification Centre opened",
                                    tone: .confirmed
                                )
                            case .closed:
                                feedback = ModeHUDFeedback(
                                    message: "Notification Centre closed",
                                    tone: .confirmed
                                )
                            case .unchanged:
                                feedback = ModeHUDFeedback(
                                    message: "Notification Centre did not change",
                                    tone: .notConfirmed
                                )
                            case .unavailable:
                                feedback = ModeHUDFeedback(
                                    message: "Shortcut sent — result not confirmed",
                                    tone: .informational
                                )
                            }
                            guard let self,
                                  self.modePickerCoordinators[source]?.isActive == true,
                                  self.modePickerCoordinators[source]?.page == .appSpecific,
                                  self.modePickerCoordinators[source]?.appSpecificTarget == .iPhoneMirroring
                            else { return }
                            self.modeHUDPresenters[source]?.flashFeedback(feedback)
                        }
                    }
                case .claude:
                    guard phase == .press else { return true }
                    if cell == ClaudeMode.pinToggleCell {
                        result = self.claudeModeActionExecutor.performTogglePin()
                    } else {
                        guard let action = ClaudeModeAction.action(for: cell) else {
                            return false
                        }
                        result = action == .chooseEffort && source.isPhysicalAdapter
                            ? self.claudeModeActionExecutor.beginEffortHold(source: source)
                            : self.claudeModeActionExecutor.perform(action)
                    }
                case .spotify, .obs, .notion, .telegram, .safari,
                     .firefox, .opera, .restreamChat, .preview, .mail, .iCue,
                     .karabinerSettings, .systemSettings, .finder,
                     .karabinerEventViewer:
                    guard phase == .press else { return true }
                    guard let action = StandardAppMode.action(for: target, cell: cell) else {
                        return false
                    }
                    result = self.applicationShortcutDispatcher.perform(
                        StandardAppModeShortcutResolver.shortcut(for: action),
                        targetBundleIdentifier: target.bundleIdentifier,
                        targetDisplayName: target.displayName
                    )
                }
                switch result {
                case .success: return true
                case .failure(let error):
                    self.modeHUDPresenters[source]?.flashProblem(error.description)
                    return false
                }
            }
            coordinator.onChromeWebsiteInput = { [weak self] requestedSource, action in
                guard let self, requestedSource == source else { return false }
                switch self.modeUtilityActionExecutor.performChromeWebsite(action) {
                case .success:
                    return true
                case .failure:
                    self.modeHUDPresenters[source]?.flashProblem(
                        "\(action.title) could not be opened"
                    )
                    return false
                }
            }
            coordinator.onNativeAppSpecificInput = { [weak self] requestedSource, target, cell, phase, _ in
                guard let self, requestedSource == source else { return false }
                if target == .vsCode {
                    // Karabiner already ran the shared top-level lifecycle.
                    // This route only marks the HUD; never classify it again.
                    return true
                }
                guard target == .codex else { return false }
                if cell == CodexModeAction.openSideChat.cell {
                    // The virtual keyboard already sent Option-Command-S.
                    return true
                }
                guard phase == .press,
                      CodexModeAction.action(for: cell) == .toggleVoiceMode
                else { return false }
                self.modeHUDPresenters[source]?.flashFeedback(ModeHUDFeedback(
                    message: "Voice mode shortcut sent",
                    tone: .informational
                ))
                return true
            }
            coordinator.onUtilityAction = { [weak self] requestedSource, action in
                guard let self, requestedSource == source else {
                    return .failed(message: nil)
                }
                // ModePicker routes only one-press Utility cards here. Keep
                // held-wheel families out so one detent can never double-fire.
                guard action.isDirectAction else { return .failed(message: nil) }
                if action == .organizeWindows {
                    return self.organizeWindowsController.start(source: source)
                        ? .started(message: action.actionTitle)
                        : .failed(message: nil)
                }
                switch self.modeUtilityActionExecutor.perform(action, source: source) {
                case .success:
                    return .performed
                case .failure(.storedPasswordAccessibilityPermissionMissing):
                    return .failed(message:
                        "Accessibility permission is required to paste the stored password"
                    )
                case .failure(.storedPasswordNotConfigured):
                    return .failed(message:
                        "Set the Utility password from the Agentic Mouse menu"
                    )
                case .failure(.storedPasswordInputBlocked):
                    return .failed(message:
                        "Mouse commands are disabled while macOS is locked"
                    )
                case .failure(.clipboardAccessibilityPermissionMissing):
                    return .failed(message:
                        action == .selectAll || action == .save || action == .cycleCurrentAppWindows
                            ? "Accessibility permission is required"
                            : "Accessibility permission is required for Copy and Paste"
                    )
                case .failure(.clipboardInputBlocked):
                    return .failed(message:
                        "Mouse commands are disabled while macOS is locked"
                    )
                case .failure(.tabAccessibilityPermissionMissing):
                    return .failed(message: "Accessibility permission is required")
                case .failure(.tabInputBlocked):
                    return .failed(message:
                        "Mouse commands are disabled while macOS is locked"
                    )
                case .failure(.organizeWindowsAccessibilityPermissionMissing):
                    return .failed(message:
                        "Accessibility permission is required to organize windows"
                    )
                case .failure(.organizeWindowsInputBlocked):
                    return .failed(message:
                        "Mouse commands are disabled while macOS is locked"
                    )
                case .failure(.quitAppAccessibilityPermissionMissing):
                    return .failed(message:
                        "Accessibility permission is required to quit the current app"
                    )
                case .failure(.quitAppInputBlocked):
                    return .failed(message:
                        "Mouse commands are disabled while macOS is locked"
                    )
                case .failure(.quitAppTargetUnavailable):
                    return .failed(message: "No app is available to quit")
                case .failure(.intelligenceOnDemandAccessibilityPermissionMissing):
                    return .failed(message:
                        "Accessibility permission is required for Intelligence on demand"
                    )
                case .failure(.intelligenceOnDemandInputBlocked):
                    return .failed(message:
                        "Mouse commands are disabled while macOS is locked"
                    )
                case .failure:
                    return .failed(message: nil)
                }
            }
            coordinator.onWheelControlChange = { [weak self] requestedSource, control in
                guard requestedSource == source else { return }
                if !source.isPhysicalAdapter {
                    // A wand card can stay armed between two gestures. Keep
                    // it off the shared tap so physical wheels never feed it.
                    guard let self else { return }
                    if self.wandVirtualWheel.activeControl != control {self.wheelChordMonitor?.onClear?(.wand,control)}
                    self.wandVirtualWheel.setActive(control)
                    if let control {self.wheelChordMonitor?.onControlChange?(.wand,control,ProcessInfo.processInfo.systemUptime)}
                    return
                }
                if control == nil {
                    self?.magnetWheelActionSequencer.cancel(source: source)
                    WindowSnapController.shared.cancel(source: source)
                    self?.wheelChordMonitor?.clear(source: source)
                    return
                }
                self?.wheelChordMonitor?.setActive(control, for: source)
            }
            coordinator.onWheelControlRelease = { [weak self] requestedSource, control in
                guard requestedSource == source else { return }
                if !source.isPhysicalAdapter {
                    guard let self, let release = self.wandVirtualWheel.release(control) else { return }
                    // Same release semantics as letting go of the physical cell.
                    self.wheelChordMonitor?.onRelease?(release, ProcessInfo.processInfo.systemUptime)
                    return
                }
                self?.wheelChordMonitor?.handle(WheelChordCommand(
                    control: control,
                    source: source,
                    phase: .release
                ))
            }
            coordinator.onKeysInput = { [weak self] requestedSource, action in
                guard let self, requestedSource == source else { return false }
                switch self.keysModeActionExecutor.perform(action) {
                case .success:
                    return true
                case .failure(.accessibilityPermissionMissing):
                    self.modeHUDPresenters[source]?.flashProblem(
                        "Accessibility permission is required for native Keys-mode actions"
                    )
                    return false
                case .failure(.passwordNotConfigured):
                    self.modeHUDPresenters[source]?.flashProblem(
                        "Set the Keys Mode password from the Agentic Mouse menu"
                    )
                    return false
                case .failure(.inputBlocked):
                    self.modeHUDPresenters[source]?.flashProblem(
                        "Mouse commands are disabled while macOS is locked"
                    )
                    return false
                case .failure:
                    return false
                }
            }
            karabinerLease?.onFailure = { [weak coordinator] _ in
                coordinator?.exit(reason: .leaseFailure)
            }
            modePickerCoordinators[source] = coordinator
        }
        startWandSelection()
        wandNewChatService.start()
    }

    // MARK: - Wand selection

    private func startWandSelection() {
        wandSelectionController?.reset()
        wandPersistentController?.reset()
        wandSelectionController = nil
        guard let coordinator = modePickerCoordinators[.wand] else { return }
        coordinator.resolveWandHomeSnapshot = { [weak self] in
            DefaultMapLegend.snapshot(
                source: .wand,
                screenshotActionState: self?.selectedAreaScreenshotController.presentationState ?? .idle,
                frontmostAppContext: self?.currentFrontmostAppModeContext()
            )
        }
        coordinator.onWandButtonPhase = { [weak self] page, home, cell, phase in
            guard let self, self.mouseCommandsAllowed, AXIsProcessTrusted() else { return false }
            return self.wandHeldKeys.handle(page:page, home:home, cell:cell, phase:phase)
        }
        coordinator.onWandHomeInput = { [weak self] cell in
            self?.performWandHomeInput(cell) == true
        }
        let controller = WandSelectionController(
            target: coordinator,
            scheduler: DispatchTickScheduler(),
            clock: SystemMonotonicClock(),
            log: Log(category: "wand-selection", sink: logSink),
            inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true }
        )
        controller.onAdjustStep = { [weak self] direction in
            self?.performWandAdjustStep(direction) ?? false
        }
        wandSelectionController = controller
        let persistent = WandPersistentController(target:coordinator,scheduler:DispatchTickScheduler(),clock:SystemMonotonicClock(),allowed:{[weak self] in self?.mouseCommandsAllowed == true})
        persistent.appGestures = { [weak self] app in
            guard let self, self.acceptsWandGesture(app) != nil else { return [] }
            return WandGestureLibrary.load(from: .standard)?.enabled(in: app) ?? []
        }
        persistent.sendGesture = { [weak self, weak coordinator] app, action in
            guard let self, let coordinator, coordinator.wandGestureApp == app,
                  let pid = self.acceptsWandGesture(app) else { return false }
            if action.cyclesSpeed {
                return app == .codex && self.codexModeActionExecutor.sendGestureCycle(pid)
            }
            return coordinator.onAppSpecificInput?(.wand, app, action.cell, .press,
                ProcessInfo.processInfo.systemUptime) == true
        }
        persistent.gestureFeedback = { [weak self] feedback in
            self?.modeHUDPresenters[.wand]?.flashFeedback(feedback)
        }
        persistent.onAdjustStep = {[weak self] direction in self?.performWandAdjustStep(direction) ?? false}
        // Keyboard actions can trigger AppKit's hide-while-typing behaviour.
        // Clear that request on opening and after a key, never on gyro frames.
        let showWandCursor = {
            DispatchQueue.main.async {
                NSCursor.setHiddenUntilMouseMoves(false)
            }
        }
        persistent.onUse = { [weak self] cell,tap in
            guard let self else {return}
            showWandCursor()
            Log(category:"wand-selection",sink:self.logSink).info("Wand HUD cell \(cell.rawValue) \(tap ? "tap" : "release")")
        }
        persistent.onDirectionalStep = { [weak self] step in
            guard let self, self.mouseCommandsAllowed, AXIsProcessTrusted() else { return false }
            switch step {
            case .key(let key):
                showWandCursor()
                if case .success = self.keysModeActionExecutor.perform(key) {return true}
            case .brightness(let increase):
                if case .success = self.modeUtilityActionExecutor.perform(increase ? .increaseDisplayBrightness : .decreaseDisplayBrightness) {return true}
            case .volume(let increase):
                if case .success = self.keysModeActionExecutor.performVolume(increase:increase) {return true}
            case .youtubeVolume(let detent, let inputTime):
                guard self.youtubeVolumeController.submitWand(detent, inputTime: inputTime) else {
                    self.modeHUDPresenters[.wand]?.flashProblem("Couldn’t send the YouTube volume change")
                    return false
                }
                return true
            case .seek(let forward):
                if self.seekWandYouTube(forward: forward) { return true }
            }
            self.modeHUDPresenters[.wand]?.flashProblem("Couldn’t send this step")
            return false
        }
        persistent.onAdjustRearm = {[weak self] in self?.wandVirtualWheel.rearmHoldAction()}
        persistent.onSwitchAppStep = {[weak self] direction in
            guard let self,self.mouseCommandsAllowed,AXIsProcessTrusted() else{return false}
            return self.wandHeldKeys.switchAppStep(direction)
        }
        // Show where a tap would go only when that tap can really be sent.
        persistent.onWillOpenHome = {[weak self] in
            guard let self,self.mouseCommandsAllowed,AXIsProcessTrusted() else{return}
            self.modeHUDPresenters[.wand]?.prepareSwitchPreview()
        }
        persistent.onQuickSwitch = {[weak self] in self?.appIconProvider.quickSwitchWasSent()}
        var showingWandHUD = false
        var onVolume = false
        persistent.onHighlight = { [weak self] id, sequence in
            guard let self, self.mouseCommandsAllowed, !self.selectedAreaScreenshotController.isCapturing else { return }
            WandContextSender.highlight(id: id, sequence: sequence)
        }
        var heartbeat = WandContextSender.Heartbeat()
        persistent.onContext = { [weak self, weak coordinator, weak persistent] active in
            guard let self else { return }
            if active && !showingWandHUD { showWandCursor() }
            showingWandHUD = active
            let volume = active && persistent?.focusedCell == .wandYouTubeVolume
            if onVolume && !volume { self.youtubeVolumeController.cancel(source: .wand) }
            onVolume = volume
            self.modeHUDPresenters[.wand]?.setWandShowingFollowUps(active && persistent?.showingFollowUps == true)
            if persistent?.openingTapSwitchesApp != true {self.modeHUDPresenters[.wand]?.endSwitchPreview()}
            let selected = self.mouseCommandsAllowed ? persistent?.selectedReviewMode : nil
            self.wandReviewIndicator.update(mode:selected)
            // The Keys repeat hint is only true while the wand HUD is open,
            // and the open HUD's centre already says "Double click to close"
            // (2026-10-30). A second floating capsule would only repeat it, so
            // the open HUD owns it alone.
            heartbeat.publish(.init(
                active: active,
                movableWindows: self.modeHUDPresenters[.wand]?.movableWindowNumbers ?? [],
                releasedAdjustment: active ? persistent?.releasedAdjustmentID : nil,
                appMode: active && coordinator?.page == .appSpecific ? coordinator?.appSpecificTarget?.rawValue : nil,
                reviewMode: active ? persistent?.reviewMode : nil,
                reviewSelection: selected,
                screenshotActive: self.mouseCommandsAllowed && self.selectedAreaScreenshotController.isCapturing,
                switchAppAdjusting: self.mouseCommandsAllowed && self.wandHeldKeys.isSwitchAppHeld
                    && persistent?.switchAppAdjusting == true && AXIsProcessTrusted()
            ))
        }
        wandPersistentController = persistent
    }

    // Ethan: tapping YouTube is the same five-second step as scrubbing left.
    private func seekWandYouTube(forward: Bool) -> Bool {
        if case .success = modeUtilityActionExecutor.performYouTubeSeek(
            forward ? .forwardFiveSeconds : .backwardFiveSeconds, source: .wand) { return true }
        return false
    }

    private func performWandHomeInput(_ cell: PhysicalCell) -> Bool {
        guard mouseCommandsAllowed, AXIsProcessTrusted() else { return false }
        if cell == .wandHandwriting {
            guard !selectedAreaScreenshotController.isCapturing else { return false }
            return WandContextSender.send(.init(active: false), beginHandwriting: true)
        }
        if cell == .wandPlayPause {
            if case .success = keysModeActionExecutor.performPlayPause() { return true }
            return false
        }
        // Switch to Codex and start one new chat, through the same create
        // service Agent Flow uses. No recording; the harness is unchanged.
        if cell == .wandCodexNewChat {
            wandNewChatService.createCodexChat()
            return true
        }
        if cell == .wandRedo {
            if case .success = keysModeActionExecutor.performRedo() { return true }
            return false
        }
        // Outer-layer quick actions: the same native keys Keys mode sends.
        if cell == .wandUndo || cell == .wandSpace || cell == .wandBackspace {
            let action: KeysModeAction = cell == .wandUndo ? .undo : cell == .wandSpace ? .insertSpace : .pressBackspace
            if case .success = keysModeActionExecutor.perform(action) { return true }
            return false
        }
        // Utility's outer Copy reuses the existing native Copy output.
        if cell == .wandCopy {
            if case .success = modeUtilityActionExecutor.perform(.copy) { return true }
            return false
        }
        if cell == .wandNextTrack {
            if case .success = keysModeActionExecutor.perform(MediaTrackAction.next) { return true }
            return false
        }
        if cell == .wandSelectAll {
            if case .success = modeUtilityActionExecutor.perform(.selectAll) { return true }
            return false
        }
        if cell == .wandSpeed { return chromeYouTubeSpeedHoldController.toggleLock(source: .wand) }
        if cell == .youtubeScrubWheelControl { return seekWandYouTube(forward: false) }
        if cell == .wandYouTubePlayPause { return youtubeClickController.togglePlayback(source: .wand) }
        switch cell.rawValue {
        case 3:
            let result = selectedAreaScreenshotController.handlePress(from: .wand)
            handleScreenshotTriggerResult(result, source: .wand)
            return true
        case 7: return postWandHomeKey(36, flags: [])
        case 11: return postWandHomeKey(48, flags: .maskCommand)
        default: return false
        }
    }

    private func postWandHomeKey(_ code: CGKeyCode, flags: CGEventFlags) -> Bool {
        guard mouseCommandsAllowed,
              let source = CGEventSource(stateID: .hidSystemState),
              let down = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: false) else { return false }
        down.flags = flags; up.flags = []
        down.post(tap: .cghidEventTap); up.post(tap: .cghidEventTap)
        return true
    }

    /// Feeds one tilt detent through the wand's private chord and then the
    /// exact handler a physical wheel ratchet uses, so every wheel family
    /// keeps its own polarity, page gate, cadence and footer feedback.
    /// Returns true only when the step reached the control's output route, so
    /// the wand's adjustment outline pulses for sent detents and never for
    /// one its policy consumed (debounce, once per hold) or that failed.
    private func activeWheelControl(for source:MouseSource) -> WheelChordControl? {
        source == .wand ? wandVirtualWheel.activeControl : wheelChordMonitor?.activeControl(for:source)
    }
    private func isDefaultWheelContext(_ source:MouseSource) -> Bool {
        modePickerCoordinators[source]?.acceptsDefaultInput ?? true
    }

    @discardableResult
    private func performWandAdjustStep(_ direction: WheelChordDirection) -> Bool {
        guard mouseCommandsAllowed, let step = wandVirtualWheel.step(direction) else { return false }
        guard wheelChordMonitor?.onStep?(step, nil) == true else {
            if let feedback = step.control.hudFeedback(
                for: step.direction,
                detentCount: step.detentCount,
                outcome: .couldNotBeSent
            ) {
                modeHUDPresenters[.wand]?.flashFeedback(feedback)
            }
            return false
        }
        return true
    }

    /// Physical down keeps the exact Code application and qualified host set;
    /// page changes do not choose a new release owner. Modern Eyes is mandatory
    /// for immediate review, so a quick up cannot fall back to staging a legacy
    /// captured file. — GPT-6.1 Sol
    private func handleVSCodeNavigation(_ command: VSCodeNavigationCommand, inputTime: TimeInterval) {
        guard let classifier = vsCodeModeGestureClassifiers[command.source] else { return }
        if command.event != .press {
            if command.event == .release,
               classifier.physicalHoldContext?.matches(command) == true,
               wheelChordMonitor?.didObserveWheelInput(.vsCodeStageRange, for: command.source) == true {
                _ = classifier.notePhysicalHoldInteraction(source: command.source, at: inputTime)
            }
            _ = classifier.handlePhysicalNavigation(command, inputTime: inputTime,
                hasTapNavigation: vsCodeNavigationPreferences.hasTapNavigation,
                allowed: { false }, emit: { _, _ in })
            return
        }
        guard mouseCommandsAllowed, permission.isTrusted, matchesVSCodeNavigationScope(command),
              let application = NSWorkspace.shared.frontmostApplication,
              ["com.microsoft.VSCode", "com.microsoft.VSCodeInsiders"].contains(application.bundleIdentifier ?? "")
        else { return }
        let hasTapNavigation = vsCodeNavigationPreferences.hasTapNavigation
        // A clear/enable write to Karabiner may lag this already-qualified
        // native proof. Keep raw metadata for release pairing, never as the
        // default-off behavior selector. Found by GPT-6.1 Sol (Better Git owner).
        // Fixed by GPT-6.1 Sol.
        let startsInEyes = command.startsInEyes(hasTapNavigation: hasTapNavigation)
        let owners = VSCodeEyesHostProof.captureOwners(startsInEyes: startsInEyes,
            applicationPID: application.processIdentifier, available: vsCodeEyesReceiptObserver.atomicNavigationOwner)
        let host = owners.input
        guard !startsInEyes || host?.code.pid == application.processIdentifier else {
            log.notice("VS Code navigation rejected from \(command.source.rawValue): atomic Eyes host is not qualified")
            vsCodeEyesReceiptObserver.requestNavigationReadiness()
            modeHUDPresenters[command.source]?.flashProblem("Better Git isn't ready. Release, then press again.")
            return
        }
        guard hasTapNavigation || (VSCodeNavigationCommand.immediateEyesCapabilities.isSubset(of: host?.capabilities ?? [])
            && host?.hasCurrentNativeProcesses == true) else {
            log.notice("VS Code navigation rejected from \(command.source.rawValue): explicit Undo/cancel host is not qualified")
            vsCodeEyesReceiptObserver.requestNavigationReadiness()
            modeHUDPresenters[command.source]?.flashProblem("Better Git isn't ready. Release, then press again.")
            return
        }
        guard hasTapNavigation || VSCodeNavigationCommand.releaseClickCapabilities.isSubset(of: host?.capabilities ?? []) else {
            log.notice("VS Code navigation rejected from \(command.source.rawValue): release-click host capability is not qualified")
            vsCodeEyesReceiptObserver.requestNavigationReadiness()
            modeHUDPresenters[command.source]?.flashProblem("Update Better Git to use clicks on release.")
            return
        }
        let originalTargetAdmission = { [weak self, application] in
            let present: Bool
            switch command.source {
            case .corsair: present = self?.corsairHardwarePresent == true
            case .razer: present = self?.razerRecoveryMonitor?.isPresent == true
            case .wand: present = false
            }
            return VSCodePhysicalHoldAdmission(hasSessionAccess: self?.mouseCommandsAllowed == true,
                hasAccessibility: self?.permission.isTrusted == true,
                hasOriginalForegroundTarget: !application.isTerminated
                    && NSWorkspace.shared.frontmostApplication?.processIdentifier == application.processIdentifier,
                hasSourceDevice: present)
        }
        _ = classifier.handlePhysicalNavigation(command, inputTime: inputTime,
            hasTapNavigation: hasTapNavigation,
            hasReleaseClickNavigation: !hasTapNavigation,
            allowed: { [weak self] in
                guard let self, originalTargetAdmission().allowsInput else { return false }
                return !startsInEyes || self.vsCodeEyesReceiptObserver.atomicNavigationOwner == host
            }, cancel: { [weak self, weak classifier, application] context in
                guard let self, let classifier,
                      classifier.physicalHoldContext?.generation == context.generation,
                      originalTargetAdmission().allowsCapturedCancellation,
                      owners.cleanup?.canCancelCapturedHold() == true,
                      let shortcut = VSCodeModeShortcutResolver.shortcut(for: .cancelMouseHold, source: command.source)
                else {
                    self?.log.notice("VS Code hold cleanup unconfirmed: original target/activation is not provable")
                    return
                }
                // This can only cancel the captured receiver hold. FINISH and
                // Undo retain full live proof; a replacement host is never used.
                // Found by Claude Opus 5.5; fixed by GPT-6.1 Sol.
                let result = self.applicationShortcutDispatcher.perform(shortcut,
                    targetBundleIdentifier: application.bundleIdentifier ?? "com.microsoft.VSCode",
                    targetDisplayName: AppSpecificTarget.vsCode.displayName,
                    targetProcessIdentifier: application.processIdentifier)
                if case .failure(let error) = result {
                    self.log.notice("VS Code hold cleanup unconfirmed: \(error.description)")
                } else {
                    self.log.info("VS Code \(command.source.rawValue) cancel-only sent; hold=\(context.generation); receiver unconfirmed")
                }
            }, emit: { [weak self, weak classifier, application] output, context in
                guard let self, let classifier,
                      classifier.physicalHoldContext?.generation == context.generation,
                      classifier.canDeliverPhysicalHold,
                      let shortcut = VSCodeModeShortcutResolver.shortcut(for: output, source: command.source)
                else { classifier?.cancel(); return }
                let result = self.applicationShortcutDispatcher.perform(shortcut,
                    targetBundleIdentifier: application.bundleIdentifier ?? "com.microsoft.VSCode",
                    targetDisplayName: AppSpecificTarget.vsCode.displayName,
                    targetProcessIdentifier: application.processIdentifier)
                if case .failure(let error) = result {
                    self.log.notice("VS Code navigation output rejected: \(error.description)")
                    classifier.cancel()
                } else {
                    self.log.info("VS Code \(command.source.rawValue) \(output.rawValue) sent; hold=\(context.generation)")
                }
            })
    }

    private func matchesVSCodeNavigationScope(_ command: VSCodeNavigationCommand) -> Bool {
        let coordinator = modePickerCoordinators[command.source]
        switch command.scope {
        case .defaultLayer: return coordinator?.isActive != true
        case .enteredVSCode:
            return coordinator?.isActive == true && coordinator?.page == .appSpecific
                && coordinator?.appSpecificTarget == .vsCode
        }
    }

    private func performVSCodeModeCommand(
        _ command: VSCodeModeCommand,
        source: MouseSource
    ) {
        if command == .toggleTerminal {
            vsCodeCommandBridge.perform(.toggleTerminal) { [weak self] result in
                guard case .failure(let error) = result else { return }
                self?.modeHUDPresenters[source]?.flashProblem(error.description)
            }
            return
        }

        guard let shortcut = VSCodeModeShortcutResolver.shortcut(for: command, source: source) else {
            modeHUDPresenters[source]?.flashProblem(
                "Could not resolve Interrupt terminal for the current keyboard layout"
            )
            return
        }

        if case .failure(let error) = applicationShortcutDispatcher.perform(
            shortcut,
            targetBundleIdentifier: AppSpecificTarget.vsCode.bundleIdentifier,
            targetDisplayName: AppSpecificTarget.vsCode.displayName
        ) {
            modeHUDPresenters[source]?.flashProblem(error.description)
        }
    }

    // MARK: - Karabiner commands

    private lazy var windowResizeController: WindowResizeController = {
        let controller = WindowResizeController()
        controller.onProblem = { [weak self] source, message in
            self?.modeHUDPresenters[source]?.flashProblem(message)
        }
        return controller
    }()

    private lazy var chromeVSCodeLayoutController: ChromeVSCodeLayoutController = {
        let controller = ChromeVSCodeLayoutController(allowed: { [weak self] source, display in
            // AX runs on a worker; session, mode and current screen geometry
            // are read only on main immediately before each native write.
            DispatchQueue.main.sync {
                guard let self, self.mouseCommandsAllowed,
                      self.modePickerCoordinators[source]?.page == .extraUtilities,
                      self.modePickerCoordinators[source]?.isActive == true else { return false }
                return ChromeVSCodeLayoutDisplay.current() == display
            }
        })
        controller.onCompletion = { [weak self] source, success, message in
            guard let self, self.mouseCommandsAllowed,
                  self.modePickerCoordinators[source]?.isActive == true,
                  self.modePickerCoordinators[source]?.page == .extraUtilities else { return }
            if success { self.modeHUDPresenters[source]?.flashFeedback(ModeHUDFeedback(message: message, tone: .informational)) }
            else { self.modeHUDPresenters[source]?.flashProblem(message) }
        }
        return controller
    }()

    private func isVSCodeStagePreviewNavigationActive(for source: MouseSource) -> Bool {
        vsCodeStagePreviewModifier.isActive(for: source)
            || vsCodeModeGestureClassifiers[source]?.isStageRangeNavigationActive == true
    }

    private func startWheelChordMonitor() {
        if let wheelChordMonitor {
            attemptToStartWheelChordMonitor(wheelChordMonitor)
            return
        }
        let monitor = ScrollWheelChordMonitor(
            permission: permission,
            inputAllowed: { [weak self] in self?.mouseCommandsAllowed == true },
            log: Log(category: "wheel-chords", sink: logSink)
        )
        monitor.isStagePreviewNavigationActive = { [weak self] source in
            self?.isVSCodeStagePreviewNavigationActive(for: source) == true
        }
        monitor.onStep = { [weak self] step, eventTime in
            guard let self else { return false }
            if let direction = step.control.vsCodeStageSelectionDirection(for: step.direction) {
                if let classifier = self.vsCodeModeGestureClassifiers[step.source],
                   classifier.physicalHoldContext != nil {
                    let inputTime = eventTime.map { Double($0) / 1_000_000_000 }
                        ?? ProcessInfo.processInfo.systemUptime
                    guard classifier.acceptsPhysicalInput(at: inputTime, maxAge: .infinity) else { return true }
                    guard classifier.canDeliverPhysicalHold else { classifier.cancel(); return false }
                }
                let preview = self.isVSCodeStagePreviewNavigationActive(for: step.source)
                    ? step.control.vsCodeStagePreviewDirection(for: step.direction) : nil
                self.scheduleStageWheel(step, eventTime: eventTime, selection: direction, preview: preview)
                return true
            }
            if step.control == .chromeVSCodeLayout {
                guard self.mouseCommandsAllowed,
                      let coordinator = self.modePickerCoordinators[step.source],
                      coordinator.isActive, coordinator.page == .extraUtilities,
                      coordinator.activeWheelControl == step.control else { return false }
                guard let display = ChromeVSCodeLayoutDisplay.current() else {
                    self.modeHUDPresenters[step.source]?.flashProblem("Dell not connected")
                    return true
                }
                self.chromeVSCodeLayoutController.request(source: step.source,
                    codeOnRight: step.direction == .down, display: display)
                return true
            }
            if step.control.windowResizeAxis != nil {
                guard self.mouseCommandsAllowed,
                      let coordinator = self.modePickerCoordinators[step.source],
                      coordinator.isActive, coordinator.page == .extraUtilities,
                      coordinator.activeWheelControl == step.control else { return false }
                // Both physical mice report an upward ratchet as .down.
                self.windowResizeController.step(source: step.source, grow: step.direction == .down)
                return true
            }
            if step.control == .codexPin {
                guard self.mouseCommandsAllowed,
                      let coordinator = self.modePickerCoordinators[step.source] else { return false }
                let time = ProcessInfo.processInfo.systemUptime
                return coordinator.toggleCodexPinFromWheel(step, inputTime: time)
            }
            if step.control == .claudePin {
                guard self.mouseCommandsAllowed,
                      let coordinator = self.modePickerCoordinators[step.source] else { return false }
                let time = ProcessInfo.processInfo.systemUptime
                return coordinator.toggleClaudePinFromWheel(step, inputTime: time)
            }
            if step.control == .screenshotPaste {
                guard self.isDefaultWheelContext(step.source),
                      self.mouseCommandsAllowed else { return false }
                let result = self.selectedAreaScreenshotController.handlePaste(from: step.source)
                self.handleScreenshotTriggerResult(result, source: step.source)
                return result == .pasted || result == .pasteQueued
            }
            if step.control == .horizontalScroll {
                self.scheduleHorizontalWheelAction(step)
                return true
            }
            if let action = step.control.youtubeSeekAction(for: step.direction) {
                self.scheduleYouTubeSeekAction(action, step: step)
                return true
            }
            if let action = step.control.youtubeVolumeAction(for: step.direction) {
                return self.scheduleYouTubeVolumeAction(action, step: step, eventTime: eventTime)
            }
            if let tabAction = step.control.chromeTabHistoryAction(for: step.direction) {
                guard let coordinator = self.modePickerCoordinators[step.source],
                      coordinator.isActive,
                      coordinator.page == .appSpecific,
                      coordinator.appSpecificTarget == .chrome,
                      coordinator.activeWheelControl == .chromeTabs
                else { return false }
                self.scheduleChromeTabAction(tabAction, step: step)
                return true
            }
            if let action = step.control.spotifyVolumeAction(for: step.direction) {
                guard let coordinator = self.modePickerCoordinators[step.source],
                      coordinator.isActive,
                      coordinator.activeWheelControl == step.control,
                      (step.control.isActiveUtilityRoute(page: coordinator.page, activeControl: coordinator.activeWheelControl)
                       || (coordinator.page == .appSpecific && coordinator.appSpecificTarget == .spotify
                           && step.control == .spotifyVolume))
                else { return false }
                self.scheduleSpotifyVolumeAction(action, step: step)
                return true
            }
            if let action = step.control.mediaTrackAction(for: step.direction) {
                guard let coordinator = self.modePickerCoordinators[step.source],
                      coordinator.isActive,
                      coordinator.page == .keys,
                      coordinator.activeWheelControl == .mediaTracks
                else { return false }
                self.performMediaTrackAction(action, step: step)
                return true
            }
            if let command = step.control.vsCodeCursorHistoryCommand(for: step.direction) {
                guard let coordinator = self.modePickerCoordinators[step.source],
                      coordinator.isActive,
                      coordinator.page == .appSpecific,
                      coordinator.appSpecificTarget == .vsCode,
                      coordinator.activeWheelControl == .vsCodeCursorHistory
                else { return false }
                self.scheduleVSCodeCursorHistoryAction(command, step: step)
                return true
            }
            if let action = step.control.codexResponseSpeedAction(for: step.direction) {
                guard let coordinator = self.modePickerCoordinators[step.source],
                      coordinator.isActive,
                      coordinator.page == .appSpecific,
                      coordinator.appSpecificTarget == .codex,
                      coordinator.activeWheelControl == .codexResponseSpeed
                else { return false }
                // Admit each ratchet before a fast release clears its hold.
                // Both wheel directions send one native Cycle speed through the embedded engine.
                switch self.codexModeActionExecutor.performResponseSpeed(action) {
                case .success:
                    self.codexAdjustmentSources[.codexResponseSpeed] = step.source
                    return true
                case .failure(let error):
                    self.modeHUDPresenters[step.source]?.flashProblem(error.description)
                    return false
                }
            }
            if let action = step.control.codexReasoningEffortAction(for: step.direction) {
                guard let coordinator = self.modePickerCoordinators[step.source],
                      coordinator.isActive,
                      coordinator.page == .appSpecific,
                      coordinator.appSpecificTarget == .codex,
                      coordinator.activeWheelControl == .codexReasoningEffort
                else { return false }
                switch self.codexModeActionExecutor.performReasoningEffort(action) {
                case .success:
                    self.codexAdjustmentSources[.codexReasoningEffort] = step.source
                    return true
                case .failure(let error):
                    self.modeHUDPresenters[step.source]?.flashProblem(error.description)
                    return false
                }
            }
            if let action = step.control.codexChatHistoryAction(for: step.direction) {
                guard let coordinator = self.modePickerCoordinators[step.source],
                      coordinator.isActive,
                      coordinator.page == .appSpecific,
                      coordinator.appSpecificTarget == .codex,
                      coordinator.activeWheelControl == .codexChatHistory
                else { return false }
                self.scheduleCodexChatHistoryAction(action, step: step)
                return true
            }
            if step.control == .claudeEffort {
                guard self.mouseCommandsAllowed, let coordinator = self.modePickerCoordinators[step.source],
                      coordinator.isActive, coordinator.page == .appSpecific,
                      coordinator.appSpecificTarget == .claude, coordinator.activeWheelControl == .claudeEffort
                else { return false }
                return self.claudeModeActionExecutor.stepEffort(source: step.source, direction: step.direction)
            }
            if let direction = step.control.claudeTabDirection(for: step.direction) {
                guard let coordinator = self.modePickerCoordinators[step.source],
                      coordinator.isActive,
                      coordinator.page == .appSpecific,
                      coordinator.appSpecificTarget == .claude,
                      coordinator.activeWheelControl == .claudeTabs
                else { return false }
                self.scheduleClaudeTabStep(direction, step: step)
                return true
            }
            if let action = step.control.topLevelSystemAction(for: step.direction) {
                // Return from the Quartz event-tap callback before posting the
                // Copy/Paste shortcut. This prevents synthetic keyboard input
                // from re-entering the callback that is still consuming the
                // source wheel event.
                self.scheduleUtilityWheelAction(action, step: step)
                return true
            }
            guard let coordinator = self.modePickerCoordinators[step.source],
                  coordinator.isActive,
                  step.control.isActiveUtilityRoute(
                    page: coordinator.page,
                    activeControl: coordinator.activeWheelControl
                  ),
                  let action = step.control.utilityAction(for: step.direction)
            else {
                return false
            }
            if action == .moveWindowLeftWithMagnet
                || action == .moveWindowRightWithMagnet {
                // Leave the Quartz wheel callback before reading AppKit
                // focus/display state. The built-in snap worker owns actual
                // serialization; no third-party animation pause is needed.
                self.scheduleMagnetAction(
                    action,
                    source: step.source,
                    detentCount: step.detentCount
                )
                return true
            }
            if action == .moveToSpaceLeft || action == .moveToSpaceRight {
                self.scheduleSpaceAction(
                    action,
                    source: step.source,
                    detentCount: step.detentCount
                )
                return true
            }
            self.scheduleUtilityWheelAction(action, step: step)
            return true
        }
        monitor.onYouTubeScrubWheelInput = { [weak self] source, isSeek in
            self?.youtubeScrubHoldController.inhibitSpeed(source: source, resumingAfterSeek: isSeek)
            self?.youtubeClickController.inhibitLongPressSequence(source: source)
        }
        monitor.onControlChange = { [weak self] source, control, inputTime in
            self?.vsCodeStagePreviewPlay.cancelAll()
            if control == .vsCodeStageRange {
                // A ready stage hold starts in Eyes mode. The mode-on request
                // follows the same source-owned range admission, with no preview
                // navigation until the user turns the wheel. The entered VS Code
                // page uses this same native lifecycle for physical mice.
                if let self,
                   self.vsCodeStagePreviewModifier.activateDefaultForReadyStage(
                    source: source,
                    appSpecificModeActive: self.modePickerCoordinators[source]?.isActive == true
                        && self.modePickerCoordinators[source]?.appSpecificTarget != .vsCode
                   ) {
                    self.performVSCodeStagePreviewMode(true, source: source,
                        initial: self.vsCodeInitialPreviewSources.contains(source))
                }
            }
            if let axis = control.windowResizeAxis,
               let pointer = CGEvent(source: nil)?.location,
               let primary = NSScreen.screens.first {
                let visibleFrames = NSScreen.screens.map { screen in
                    let frame = screen.visibleFrame
                    return CGRect(x: frame.minX, y: primary.frame.maxY - frame.maxY,
                                  width: frame.width, height: frame.height)
                }
                if let bounds = visibleFrames.first(where: { $0.contains(pointer) }) {
                    self?.windowResizeController.begin(source: source, axis: axis, pointer: pointer, bounds: bounds)
                }
                return
            }
            guard control == .youtubeScrub else { return }
            let volumeModifierActive = self?.wheelChordMonitor?.isYouTubeVolumeModifierActive(for: source) == true
            guard let hasVolumeFollowup = self?.youtubeClickController.press(source: source, time: inputTime,
                canArmLongPress: !volumeModifierActive) else { return }
            self?.youtubeVolumeController.begin(source: source)
            self?.wheelChordMonitor?.setYouTubeFollowupVolumeArmed(hasVolumeFollowup, for: source)
            self?.youtubeScrubHoldController.press(
                source: source,
                volumeModifierActive: volumeModifierActive,
                inputTime: inputTime
            )
        }
        monitor.onClear = { [weak self] source, nextControl in
            if nextControl != .claudeEffort { self?.claudeModeActionExecutor.endEffortHold(source: source) }
            self?.youtubeVolumeController.cancel(source: source)
            self?.magnetWheelActionSequencer.cancel(source: source)
            WindowSnapController.shared.cancel(source: source)
            if self?.activeWheelControl(for: source) == .codexResponseSpeed {
                self?.codexModeActionExecutor.cancelResponseSpeed()
            }
            if self?.activeWheelControl(for: source) == .codexReasoningEffort {
                self?.codexModeActionExecutor.cancelReasoningEffort()
            }
            // An adjacent click can arrive before the 200 ms range timer.
            // Preserve its latch only when that same range is being armed.
            if nextControl != .vsCodeStageRange {
                self?.clearVSCodeStagePreviewModifier(source: source)
            }
            self?.chromeVSCodeLayoutController.cancel(source: source)
            self?.windowResizeController.cancel(source: source)
            // Arming a wheel control also clears the previous chord. Only
            // an actual teardown should discard a released YouTube lock. — GPT-6.3 Astra
            self?.youtubeScrubHoldController.cancel(source: source, preserveLock: nextControl != nil)
            if nextControl != .youtubeScrub { self?.youtubeClickController.cancel(source: source) }
        }
        monitor.onRelease = { [weak self] release, inputTime in
            if release.control == .vsCodeStageRange {
                self?.clearVSCodeStagePreviewModifier(source: release.source, reason: .ownerRelease)
            }
            switch release.control {
            case .cycleWindows:
                guard let self, self.mouseCommandsAllowed else { return }
                self.modePickerCoordinators[release.source]?.finishUtilityWheelClick(release)
            case .codexResponseSpeed:
                self?.codexModeActionExecutor.cancelResponseSpeed()
                guard let self, let coordinator = self.modePickerCoordinators[release.source],
                      coordinator.isActive, coordinator.page == .appSpecific,
                      coordinator.appSpecificTarget == .codex,
                      coordinator.activeWheelControl == .codexResponseSpeed,
                      let result = self.codexModeActionExecutor.performResponseSpeedClick(release)
                else { return }
                switch result {
                case .success:
                    self.codexAdjustmentSources[.codexResponseSpeed] = release.source
                case .failure(let error):
                    self.modeHUDPresenters[release.source]?.flashProblem(error.description)
                }
            case .codexReasoningEffort:
                self?.codexModeActionExecutor.cancelReasoningEffort()
            case .windowWidth, .windowHeight:
                self?.windowResizeController.cancel(source: release.source)
            case .magnetWindow:
                self?.magnetWheelActionSequencer.cancel(source: release.source)
                WindowSnapController.shared.cancel(source: release.source)
            case .youtubeScrub:
                guard let self else { return }
                guard self.mouseCommandsAllowed, self.isDefaultWheelContext(release.source) else {
                    self.youtubeScrubHoldController.cancel(source: release.source)
                    self.youtubeClickController.cancel(source: release.source)
                    return
                }
                // The wheel already ended the old boost. Preserve a deliberate
                // wheel-click lock made after 2× resumed on this same hold.
                let isShortClick = self.youtubeScrubHoldController.release(source: release.source, inputTime: inputTime)
                self.youtubeClickController.release(source: release.source, time: inputTime,
                    isShortClick: isShortClick, didObserveWheelInput: release.didObserveWheelInput)
            case .screenshotPaste:
                guard let self, !release.didObserveWheelInput, self.mouseCommandsAllowed,
                      self.isDefaultWheelContext(release.source) else { return }
                let result = self.selectedAreaScreenshotController.handlePress(from: release.source)
                self.handleScreenshotTriggerResult(result, source: release.source)
            case .chromeVSCodeLayout:
                // A release emits nothing; finish the already accepted discrete layout.
                return
            case .codexPin, .claudePin:
                // Either wheel direction toggles once per hold; release never acts.
                return
            case .mediaTracks:
                guard !release.didObserveWheelInput else { return }
                self?.performKeysMediaTrackClick(from: release.source)
            case .clipboard:
                // The wand's Space is its own outer card; letting go of its
                // Copy / Paste (dotted mode's exit) never also types Space.
                guard let self, release.source != .wand, !release.didObserveWheelInput, self.mouseCommandsAllowed,
                      self.isDefaultWheelContext(release.source) else { return }
                if case .failure(let error) = self.keysModeActionExecutor.perform(.insertSpace) {
                    self.log.error("Copy/Paste click could not insert space: \(error)")
                }
            case .horizontalScroll, .youtubeVolume, .brightness, .zoom,
                 .systemOverview, .applicationWindows, .spaces,
                 .chromeTabs, .spotifyVolume, .spotifyUtilityVolume, .vsCodeCursorHistory, .vsCodeStageRange,
                 .codexChatHistory, .claudeTabs, .claudeEffort:
                return
            }
        }
        monitor.onYouTubeVolumeModifierChange = { [weak self] source in
            let isHeld = self?.wheelChordMonitor?.isYouTubeVolumeModifierActive(for: source) == true
            if isHeld {
                self?.youtubeScrubHoldController.inhibitSpeed(source: source)
                self?.youtubeClickController.inhibitLongPressSequence(source: source)
            }
            self?.defaultMapHintCoordinators[source]?.refresh()
        }
        monitor.onYouTubeVolumeModifierRelease = { [weak self] release in
            guard !release.didUseVolumeWheel else { return }
            self?.performTopLevelForward(from: release.source)
        }
        monitor.onProblem = { [weak self] source, message in
            self?.modeHUDPresenters[source]?.flashProblem(message)
        }
        monitor.onDiagnostic = { [weak self] source, message in
            self?.defaultMapHintCoordinators[source]?.flashWheelDiagnostic(
                source: source,
                message: message
            )
        }
        wheelChordMonitor = monitor
        attemptToStartWheelChordMonitor(monitor)
    }

    private func attemptToStartWheelChordMonitor(_ monitor: ScrollWheelChordMonitor) {
        guard !monitor.isRunning else { return }
        do {
            try monitor.start()
            if wheelChordLastProblem != nil {
                log.info("wheel-chord event tap recovered")
            }
            wheelChordLastProblem = nil
        } catch {
            let problem = String(describing: error)
            guard wheelChordLastProblem != problem else { return }
            wheelChordLastProblem = problem
            log.notice("wheel-chord event tap unavailable: \(problem)")
            MouseSource.allCases.compactMap { modeHUDPresenters[$0] }.forEach {
                $0.flashProblem("Wheel controls unavailable: \(problem)")
            }
        }
    }

    private func scheduleHorizontalWheelAction(_ step: WheelChordStateMachine.Step) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.mouseCommandsAllowed else { return }
            let linesPerRatchet = self.configuration.input.horizontalScrollLinesPerRatchet
            guard ScrollWheelChordMonitor.postHorizontalWheel(
                step.direction,
                linesPerRatchet: linesPerRatchet
            ) else {
                self.explainBlockedAction(step.source, "Couldn’t send Horizontal Scroll. Try scrolling again.")
                return
            }
            self.log.info(
                "Horizontal Scroll ratchet \(step.detentCount) posted from "
                    + "\(step.source.displayName) wheel chord at \(linesPerRatchet) lines/ratchet"
            )
            self.flashWheelActionFeedback(step)
        }
    }

    private func scheduleYouTubeSeekAction(
        _ action: YouTubeSeekAction,
        step: WheelChordStateMachine.Step
    ) {
        DispatchQueue.main.async { [weak self] in
            guard let self,
                  self.mouseCommandsAllowed,
                  self.activeWheelControl(for: step.source) == .youtubeScrub
            else { return }
            switch self.modeUtilityActionExecutor.performYouTubeSeek(action, source: step.source) {
            case .success:
                self.log.info(
                    "YouTube \(action.seconds > 0 ? "+5" : "−5") sec ratchet "
                        + "\(step.detentCount) requested through the VoiceInk bridge from "
                        + step.source.displayName
                )
                self.flashWheelActionFeedback(step)
            case .failure:
                self.flashWheelActionFeedback(step, outcome: .couldNotBeSent)
            }
        }
    }

    /// Queue only an accepted volume ratchet. The caller retains its original
    /// hold/input generation across ordinary release, never across teardown.
    /// Found and fixed by GPT-6.1 Sol. — GPT-6.1 Sol
    private func scheduleYouTubeVolumeAction(
        _ action: YouTubeVolumeAction,
        step: WheelChordStateMachine.Step,
        eventTime: CGEventTimestamp?
    ) -> Bool {
        guard mouseCommandsAllowed, activeWheelControl(for: step.source) == .youtubeScrub,
              wheelChordMonitor?.isYouTubeVolumeModifierActive(for: step.source) == true else { return false }
        let inputTime = eventTime.map { Double($0) / 1_000_000_000 } ?? ProcessInfo.processInfo.systemUptime
        let accepted = youtubeVolumeController.submit(action, step: step, inputTime: inputTime)
        if !accepted {
            log.notice("YouTube volume step rejected before queueing from \(step.source.displayName)")
            flashWheelActionFeedback(step, outcome: .couldNotBeQueued)
        }
        return accepted
    }

    private func scheduleChromeTabAction(
        _ tabAction: ChromeTabHistoryAction,
        step: WheelChordStateMachine.Step
    ) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.mouseCommandsAllowed else { return }
            let result = self.modeUtilityActionExecutor.performChromeTabHistory(tabAction)
            switch result {
            case .success:
                let direction = tabAction == .forward ? "forward" : "back"
                self.log.info(
                    "Chrome tab-history \(direction) ratchet \(step.detentCount) posted from "
                        + "\(step.source.displayName) wheel chord"
                )
                self.flashWheelActionFeedback(step)
            case .failure:
                self.modeHUDPresenters[step.source]?.flashProblem(
                    "Could not send Chrome tab-history request"
                )
                self.flashWheelActionFeedback(
                    step,
                    outcome: .couldNotBeSent
                )
            }
        }
    }

    private func scheduleSpotifyVolumeAction(
        _ action: StandardAppModeAction,
        step: WheelChordStateMachine.Step
    ) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.mouseCommandsAllowed else { return }
            let event: DevelopmentGestureTrace.Event = step.direction == step.control.physicalUpDirection ? .spotifyUp : .spotifyDown
            let result = self.applicationShortcutDispatcher.perform(
                StandardAppModeShortcutResolver.shortcut(for: action),
                targetBundleIdentifier: AppSpecificTarget.spotify.bundleIdentifier,
                targetDisplayName: AppSpecificTarget.spotify.displayName
            )
            switch result {
            case .success:
                self.gestureTrace?.record(event, .sent, source: step.source)
                self.log.info(
                    "Spotify \(action.title.lowercased()) ratchet \(step.detentCount) posted from "
                        + "\(step.source.displayName) wheel chord"
                )
                self.flashWheelActionFeedback(step)
            case .failure(let error):
                self.gestureTrace?.record(event, .failed, source: step.source)
                self.modeHUDPresenters[step.source]?.flashProblem(error.description)
                self.flashWheelActionFeedback(
                    step,
                    outcome: .couldNotBeSent
                )
            }
        }
    }

    private func performMediaTrackAction(
        _ action: MediaTrackAction,
        step: WheelChordStateMachine.Step
    ) {
        // The wheel state machine and Keys coordinator have already accepted
        // this exact detent. Post before a fast physical release can clear the
        // held control and make an accepted wheel step disappear.
        switch keysModeActionExecutor.perform(action) {
        case .success:
            log.info(
                "\(action.actionTitle) ratchet \(step.detentCount) posted from "
                    + "\(step.source.displayName) Keys wheel chord"
            )
            flashWheelActionFeedback(step)
        case .failure:
            flashWheelActionFeedback(step, outcome: .couldNotBeSent)
        }
    }

    private func performKeysMediaTrackClick(from source: MouseSource) {
        guard mouseCommandsAllowed,
              let coordinator = modePickerCoordinators[source],
              coordinator.isActive,
              coordinator.page == .keys,
              coordinator.activeWheelControl == .mediaTracks
        else { return }
        switch keysModeActionExecutor.perform(.next) {
        case .success:
            log.info("Next Track posted from \(source.displayName) Keys click")
            modeHUDPresenters[source]?.flashFeedback(ModeHUDFeedback(
                message: "Next Track sent",
                tone: .informational
            ))
        case .failure:
            modeHUDPresenters[source]?.flashFeedback(ModeHUDFeedback(
                message: "Next Track could not be sent",
                tone: .notConfirmed
            ))
        }
    }

    private var acceptsWandEditorHistory: Bool {
        guard mouseCommandsAllowed, !isQuitInProgress, !updatePrepared,
              NSEvent.pressedMouseButtons == 0,
              NSEvent.modifierFlags.intersection([.shift, .control, .command, .option]).isEmpty,
              !wandHeldKeys.hasHeldKey, !wandChatCreationStatus.isVisible,
              wandPersistentController?.pinnedReviewCell == nil,
              selectedAreaScreenshotController.presentationState == .idle,
              colorProofCoordinator?.isActive != true, stageWheelInFlight.isEmpty,
              !modePickerCoordinators.values.contains(where: { $0.isActive }),
              !multiTapCoordinators.values.contains(where: { $0.isActive }) else { return false }
        return MouseSource.allCases.allSatisfy { source in
            let classifier = vsCodeModeGestureClassifiers[source]
            return activeWheelControl(for: source) == nil
                && classifier?.physicalHoldContext == nil && classifier?.isStageHoldReady != true
                && !isVSCodeStagePreviewNavigationActive(for: source)
        }
    }

    private func scheduleVSCodeCursorHistoryAction(
        _ command: VSCodeModeCommand,
        step: WheelChordStateMachine.Step
    ) {
        DispatchQueue.main.async { [weak self] in
            guard let self,
                  self.mouseCommandsAllowed,
                  self.activeWheelControl(for: step.source)
                    == .vsCodeCursorHistory
            else { return }
            let action: VSCodeCommandBridge.Action = command == .navigateForward
                ? .cursorHistoryForward
                : .cursorHistoryBack
            self.vsCodeCommandBridge.perform(action) { [weak self] result in
                guard let self else { return }
                switch result {
                case .success:
                    let direction = command == .navigateForward ? "forward" : "back"
                    self.log.info(
                        "VS Code cursor history \(direction) ratchet \(step.detentCount) "
                            + "requested through the direct VS Code bridge from "
                            + "\(step.source.displayName)"
                    )
                    self.flashWheelActionFeedback(step)
                case .failure(let error):
                    self.modeHUDPresenters[step.source]?.flashProblem(error.description)
                    self.flashWheelActionFeedback(
                        step,
                        outcome: .couldNotBeSent
                    )
                }
            }
        }
    }

    private func scheduleStageWheel(
        _ step: WheelChordStateMachine.Step, eventTime: CGEventTimestamp?,
        selection: VSCodeStageSelectionDirection, preview: VSCodeStagePreviewDirection?
    ) {
        let source = step.source
        let ownerGeneration = vsCodeModeGestureClassifiers[source]?.physicalHoldContext?.generation
        // Remember the newest input even when its navigation delivery is coalesced.
        // Found by GPT-6.2 Sol; fixed by GPT-6.1 Sol.
        if let preview {
            let now = ProcessInfo.processInfo.systemUptime
            let inputTime = eventTime.map { min(now, Double($0) / 1_000_000_000) } ?? now
            vsCodeStagePreviewPlay.recordPreviewWheel(source: source, direction: preview, inputTime: inputTime)
        }
        guard stageWheelInFlight[source] == nil else { return }
        let delivery = eventTime.map { _ in UUID() }
        stageWheelInFlight[source] = delivery

        // Preserve the physical wheel time through both the main queue and LaunchServices.
        // Use wall milliseconds on the wire since Swift and Node have different uptime origins.
        let uptime = DispatchTime.now().uptimeNanoseconds
        let wheelAtMs = eventTime.map { timestamp in
            let age = timestamp > 0 && timestamp <= uptime ? (uptime - timestamp) / 1_000_000 : 0
            return Int64(Date().timeIntervalSince1970 * 1000) - Int64(age)
        }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.stageWheelInFlight[source] == delivery else { return }
            if let ownerGeneration {
                guard let classifier = self.vsCodeModeGestureClassifiers[source],
                      classifier.physicalHoldContext?.generation == ownerGeneration,
                      classifier.canDeliverPhysicalHold else {
                    self.stageWheelInFlight[source] = nil
                    return
                }
            }
            guard self.mouseCommandsAllowed, self.activeWheelControl(for: source) == .vsCodeStageRange else {
                self.stageWheelInFlight[source] = nil
                return
            }
            let completed: VSCodeCommandBridge.Completion = { [weak self] result in
                guard let self, self.stageWheelInFlight[source] == delivery else { return }
                self.stageWheelInFlight[source] = nil
                switch result {
                case .success:
                    let action = preview.map { "preview \($0.rawValue)" } ?? "selection \(selection.rawValue)"
                    self.log.info("VS Code stage \(action) ratchet \(step.detentCount) requested through Better Git from \(source.displayName)")
                    if preview == nil { self.flashWheelActionFeedback(step) }
                case .failure(let error):
                    // This older wheel delivery does not own a newer Play click.
                    // Play completions and real context loss own cancellation.
                    // Found by GPT-6.2 Sol; fixed by GPT-6.1 Sol.
                    self.modeHUDPresenters[source]?.flashProblem(error.description)
                    if preview == nil { self.flashWheelActionFeedback(step, outcome: .couldNotBeSent) }
                }
            }
            if let preview {
                self.vsCodeCommandBridge.performStagePreviewNavigation(preview, source: source, wheelAtMs: wheelAtMs, completion: completed)
            } else {
                self.vsCodeCommandBridge.performStageSelection(selection, source: source, wheelAtMs: wheelAtMs, completion: completed)
            }
        }
    }

    private func performVSCodeStagePreviewPress(
        _ direction: VSCodeStagePreviewDirection,
        source: MouseSource
    ) {
        guard mouseCommandsAllowed,
              wheelChordMonitor?.activeControl(for: source) == .vsCodeStageRange,
              isVSCodeStagePreviewNavigationActive(for: source) else { return }
        vsCodeCommandBridge.performStagePreviewNavigation(direction, source: source) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success:
                self.log.info("VS Code stage preview \(direction.rawValue) button requested from \(source.displayName)")
            case .failure(let error):
                self.modeHUDPresenters[source]?.flashProblem(error.description)
            }
        }
    }

    private func performVSCodeStagePreviewMode(_ active: Bool, source: MouseSource, initial: Bool = false) {
        if !active { vsCodeStagePreviewPlay.cancel(source: source) }
        guard mouseCommandsAllowed,
              !active || wheelChordMonitor?.activeControl(for: source) == .vsCodeStageRange
        else { return }
        vsCodeCommandBridge.performStagePreviewMode(active, source: source, initial: initial) { [weak self] result in
            switch result {
            case .success:
                self?.log.info("VS Code stage preview mode \(active ? "on" : "off") requested from \(source.displayName)")
            case .failure(let error):
                self?.log.notice("VS Code stage preview mode request failed: \(error.description)")
            }
        }
    }

    private func clearVSCodeStagePreviewModifier(
        source: MouseSource,
        reason: VSCodeStagePreviewModifierState.CleanupReason = .cancellation
    ) {
        vsCodeStagePreviewPlay.cancel(source: source)
        stageWheelInFlight[source] = nil
        vsCodeInitialPreviewSources.remove(source)
        if vsCodeStagePreviewModifier.clear(source: source, reason: reason) {
            performVSCodeStagePreviewMode(false, source: source)
        }
    }

    private func showCodexAdjustmentFeedback(
        _ control: WheelChordControl, _ feedback: CodexActionFeedback
    ) {
        guard let source = codexAdjustmentSources[control],
              let coordinator = modePickerCoordinators[source],
              coordinator.isActive, coordinator.page == .appSpecific,
              coordinator.appSpecificTarget == .codex
        else { return }
        let hudFeedback: ModeHUDFeedback
        switch feedback {
        case .checking(let message), .sentUnverified(let message):
            hudFeedback = ModeHUDFeedback(message: message, tone: .informational)
        case .confirmed(let message):
            hudFeedback = ModeHUDFeedback(message: message, tone: .confirmed)
        case .notConfirmed(let message):
            hudFeedback = ModeHUDFeedback(message: message, tone: .notConfirmed)
        }
        modeHUDPresenters[source]?.flashFeedback(hudFeedback)
    }

    private func scheduleCodexChatHistoryAction(
        _ action: CodexChatHistoryAction,
        step: WheelChordStateMachine.Step
    ) {
        DispatchQueue.main.async { [weak self] in
            guard let self,
                  self.mouseCommandsAllowed,
                  self.activeWheelControl(for: step.source)
                    == .codexChatHistory
            else { return }
            switch self.codexModeActionExecutor.performChatHistory(action) {
            case .success:
                self.log.info(
                    "Codex chat \(action == .forward ? "forward" : "back") "
                        + "ratchet \(step.detentCount) posted from "
                        + "\(step.source.displayName) wheel chord"
                )
                self.flashWheelActionFeedback(step)
            case .failure(let error):
                self.modeHUDPresenters[step.source]?.flashProblem(error.description)
                self.flashWheelActionFeedback(step, outcome: .couldNotBeSent)
            }
        }
    }

    private func scheduleClaudeTabStep(
        _ direction: WheelChordDirection,
        step: WheelChordStateMachine.Step
    ) {
        DispatchQueue.main.async { [weak self] in
            guard let self,
                  self.mouseCommandsAllowed,
                  self.activeWheelControl(for: step.source) == .claudeTabs,
                  let coordinator = self.modePickerCoordinators[step.source],
                  coordinator.isActive, coordinator.page == .appSpecific,
                  coordinator.appSpecificTarget == .claude,
                  coordinator.activeWheelControl == .claudeTabs
            else { return }
            switch self.claudeModeActionExecutor.performTabStep(direction) {
            case .success:
                self.flashWheelActionFeedback(step)
            case .failure(let error):
                self.modeHUDPresenters[step.source]?.flashProblem(error.description)
                self.flashWheelActionFeedback(step, outcome: .couldNotBeSent)
            }
        }
    }

    private func scheduleUtilityWheelAction(
        _ action: ModeUtilityAction,
        step: WheelChordStateMachine.Step
    ) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.mouseCommandsAllowed else { return }
            switch self.modeUtilityActionExecutor.perform(action) {
            case .success:
                self.log.info(
                    "\(action.actionTitle) ratchet \(step.detentCount) posted from "
                        + "\(step.source.displayName) wheel chord"
                )
                self.flashWheelActionFeedback(step)
            case .failure:
                if step.control.topLevelCell == nil {
                    self.modeHUDPresenters[step.source]?.flashProblem(
                        "\(action.actionTitle) could not be performed"
                    )
                }
                self.flashWheelActionFeedback(
                    step,
                    outcome: .couldNotBeSent
                )
            }
        }
    }

    private func scheduleSpaceAction(
        _ action: ModeUtilityAction,
        source: MouseSource,
        detentCount: Int
    ) {
        let shortcutName: String
        switch action {
        case .moveToSpaceLeft:
            shortcutName = "CTRL-FN-LEFT"
        case .moveToSpaceRight:
            shortcutName = "CTRL-FN-RIGHT"
        default:
            modeHUDPresenters[source]?.flashProblem("Unexpected top-level Space action")
            return
        }

        DispatchQueue.main.async { [weak self] in
            guard let self, self.mouseCommandsAllowed else { return }
            switch self.modeUtilityActionExecutor.perform(action) {
            case .success:
                let direction: WheelChordDirection = action == .moveToSpaceRight ? .up : .down
                self.flashWheelActionFeedback(.init(
                    source: source,
                    control: .spaces,
                    direction: direction,
                    detentCount: detentCount
                ))
                self.spaceDiagnosticGeneration &+= 1
                let generation = self.spaceDiagnosticGeneration
                self.pendingSpaceDiagnostic = PendingSpaceDiagnostic(
                    source: source,
                    actionTitle: action.actionTitle,
                    detentCount: detentCount,
                    sentAt: ProcessInfo.processInfo.systemUptime,
                    generation: generation
                )
                self.log.info(
                    "\(shortcutName) posted from \(source.displayName) Utility wheel chord"
                )
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                    guard let self,
                          self.pendingSpaceDiagnostic?.generation == generation
                    else { return }
                    self.pendingSpaceDiagnostic = nil
                    let message = "\(action.actionTitle) sent · \(detentCount) "
                        + "\(Self.ratchetNoun(detentCount).lowercased()) · "
                        + "no Space change observed"
                    self.log.notice("wheel diagnostic: \(source.displayName): \(message)")
                    guard self.modePickerCoordinators[source]?.isActive == true else { return }
                    self.modeHUDPresenters[source]?.flashFeedback(
                        ModeHUDFeedback(message: message, tone: .notConfirmed)
                    )
                }
            case .failure(let error):
                self.pendingSpaceDiagnostic = nil
                self.log.notice(
                    "\(shortcutName) failed from \(source.displayName) wheel chord: \(error)"
                )
                self.modeHUDPresenters[source]?.flashProblem(
                    "\(shortcutName) could not be posted: \(error)"
                )
                let direction: WheelChordDirection = action == .moveToSpaceRight ? .up : .down
                self.flashWheelActionFeedback(
                    .init(
                        source: source,
                        control: .spaces,
                        direction: direction,
                        detentCount: detentCount
                    ),
                    outcome: .couldNotBeSent
                )
            }
        }
    }

    private func scheduleMagnetAction(
        _ action: ModeUtilityAction,
        source: MouseSource,
        detentCount: Int
    ) {
        DispatchQueue.main.async { [weak self] in
            guard let self,
                  self.mouseCommandsAllowed,
                  self.activeWheelControl(for: source) == .magnetWindow
            else {
                return
            }
            let accepted = self.magnetWheelActionSequencer.enqueue(.init(
                action: action,
                source: source,
                detentCount: detentCount
            ))
            guard accepted else {
                self.log.notice(
                    "\(action.actionTitle) ratchet \(detentCount) rejected because the "
                        + "bounded Magnet queue is full or input became inactive"
                )
                let direction: WheelChordDirection = action == .moveWindowLeftWithMagnet
                    ? .up
                    : .down
                self.flashWheelActionFeedback(
                    .init(
                        source: source,
                        control: .magnetWindow,
                        direction: direction,
                        detentCount: detentCount
                    ),
                    outcome: .couldNotBeQueued
                )
                return
            }
            self.log.info(
                "\(action.actionTitle) ratchet \(detentCount) queued from "
                    + "\(source.displayName); pending "
                    + "\(self.magnetWheelActionSequencer.pendingCount)"
            )
        }
    }

    private func performSequencedMagnetAction(
        _ request: MagnetWheelActionSequencer.Request
    ) {
        switch modeUtilityActionExecutor.perform(request.action, source: request.source) {
        case .success:
            log.info(
                "\(request.action.actionTitle) ratchet \(request.detentCount) posted from "
                    + "\(request.source.displayName) wheel chord"
            )
            let direction: WheelChordDirection = request.action == .moveWindowLeftWithMagnet
                ? .up
                : .down
            flashWheelActionFeedback(.init(
                source: request.source,
                control: .magnetWindow,
                direction: direction,
                detentCount: request.detentCount
            ))
        case .failure(let error):
            log.notice(
                "\(request.action.actionTitle) ratchet \(request.detentCount) failed from "
                    + "\(request.source.displayName) wheel chord: \(error)"
            )
            modeHUDPresenters[request.source]?.flashProblem(
                "\(request.action.actionTitle) could not be posted: \(error)"
            )
            let direction: WheelChordDirection = request.action == .moveWindowLeftWithMagnet
                ? .up
                : .down
            flashWheelActionFeedback(
                .init(
                    source: request.source,
                    control: .magnetWindow,
                    direction: direction,
                    detentCount: request.detentCount
                ),
                outcome: .couldNotBeSent
            )
        }
    }

    /// Presents one uniform, source-specific result after a held-wheel output
    /// route accepts or rejects the action. Runtime pages already own a visible
    /// HUD; top-level actions may update only an already-open Default legend.
    private func flashWheelActionFeedback(
        _ step: WheelChordStateMachine.Step,
        outcome: WheelChordActionOutcome = .sent
    ) {
        guard let feedback = step.control.hudFeedback(
            for: step.direction,
            detentCount: step.detentCount,
            outcome: outcome
        ) else { return }
        // Volume shares the Default scrub cell without owning a separate
        // topLevelCell. Keep refusals in its already-open Default legend.
        // Found and fixed by GPT-6.1 Sol.
        if step.control.topLevelCell != nil || step.control == .youtubeVolume {
            defaultMapHintCoordinators[step.source]?.flashWheelFeedback(
                source: step.source,
                feedback: feedback
            )
            return
        }
        guard modePickerCoordinators[step.source]?.isActive == true else { return }
        modeHUDPresenters[step.source]?.flashFeedback(feedback)
    }

    private static func ratchetNoun(_ count: Int) -> String {
        count == 1 ? "RATCHET" : "RATCHETS"
    }

    // Ethan wants to know what stopped a press even with the legend hidden.
    // Never open it or let a stale failure cross the session boundary.
    private func explainBlockedAction(_ source: MouseSource, _ message: String) {
        guard mouseCommandsAllowed else { return }
        if defaultMapHintCoordinators[source]?.flashActionProblem(source: source, message: message) == true { return }
        if modePickerCoordinators[source]?.isActive == true, let hud = modeHUDPresenters[source], hud.isVisible {
            hud.flashProblem(message)
            return
        }
        recordingInputNotice.notice.show(message)
    }

    private func performNextWindow(_ action: ModeUtilityAction, source: MouseSource) {
        switch modeUtilityActionExecutor.perform(action, source: source) {
        case .success:
            gestureTrace?.record(.nextWindow, .sent, source: source)
        case .failure(let error):
            gestureTrace?.record(.nextWindow, .failed, source: source)
            log.notice("Next window shortcut failed: \(error)")
            guard error != .clipboardInputBlocked else { return }
            explainBlockedAction(source, error == .clipboardAccessibilityPermissionMissing
                ? "Allow Agentic Mouse in Accessibility to switch windows."
                : "Couldn’t send Next Window. Try the keyboard shortcut.")
        }
    }

    private func startKarabinerUserCommands() {
        if let userCommandReceiver {
            guard !userCommandReceiver.isHealthy else { return }
            log.notice("Karabiner user-command socket disappeared; rebinding")
            userCommandReceiver.stop()
            self.userCommandReceiver = nil
        }
        let receiver = KarabinerUserCommandReceiver()
        do {
            try receiver.start { [weak self] data, inputTime in
                guard let self, self.mouseCommandsAllowed else {
                    self?.log.notice("ignored a mouse command while the macOS session was inactive")
                    return
                }
                // Pending updates recheck after the complete command transition,
                // including a Default held-wheel release. No pending offer is a no-op.
                defer { self.updater?.resumeIfIdle() }
                if RecordingInputNotice.matches(data) {
                    self.recordingInputNotice.check(inputTime: inputTime)
                    return
                }
                if self.floatingMouseClutch.handle(data, inputTime: inputTime) { return }
                if let command = try? VSCodeEyesBeginGate.Command.decode(data) {
                    let admitted = self.vsCodeEyesBeginGate.handle(command)
                    self.log.info("VS Code atomic Eyes gate \(admitted && command.enabled ? "enabled" : "off")")
                    return
                }
                if let command = try? WandChatCreationStatusCommand.decode(data) {
                    self.wandChatCreationStatus.handle(command)
                    return
                }
                if let history = WandVSCodeHistoryRequest.decode(data) {
                    self.wandVSCodeHistory.handle(history, received: inputTime,
                        allowed: { self.acceptsWandEditorHistory }, bridge: self.vsCodeCommandBridge) { [weak self] result in
                        if case .failure = result { self?.log.notice("VS Code declined Wand cursor history") }
                    }
                    return
                }
                if let command = try? VSCodeNavigationCommand.decode(data) {
                    self.handleVSCodeNavigation(command, inputTime: inputTime)
                    return
                }
                if let command = try? ModePickerCommand.decode(data) {
                    if command.phase == .press {
                        _ = self.vsCodeModeGestureClassifiers[command.source]?.notePhysicalHoldInteraction(source: command.source, at: inputTime)
                    }
                    self.modePickerCoordinators[command.source]?.handle(command, inputTime: inputTime)
                    return
                }
                if let command = try? WheelChordCommand.decodeTopLevel(data) {
                    if command.control == .vsCodeStageRange, command.phase == .press {
                        if command.initialPreview == true { self.vsCodeInitialPreviewSources.insert(command.source) }
                        else { self.vsCodeInitialPreviewSources.remove(command.source) }
                    }
                    if command.control == .vsCodeStageRange, command.phase == .release {
                        // Even a short owner hold must clear a click latched
                        // before the range was armed, without waiting for onRelease.
                        // The separate mode-off URI can overtake Karabiner's
                        // stage-release shortcut. Better Git owns release cleanup.
                        self.clearVSCodeStagePreviewModifier(source: command.source, reason: .ownerRelease)
                    }
                    self.wheelChordMonitor?.handle(command, inputTime: inputTime)
                    return
                }
                if let command = try? VSCodeStagePreviewCommand.decode(data) {
                    _ = self.vsCodeModeGestureClassifiers[command.source]?.notePhysicalHoldInteraction(source: command.source, at: inputTime)
                    self.performVSCodeStagePreviewPress(command.direction, source: command.source)
                    return
                }
                if let command = try? VSCodeStagePreviewModifierCommand.decode(data) {
                    let stageRangeActive = self.wheelChordMonitor?.activeControl(for: command.source)
                        == .vsCodeStageRange
                    if let active = self.vsCodeStagePreviewModifier.handle(
                        command,
                        whileStageRangeActive: stageRangeActive
                    ) {
                        _ = self.vsCodeModeGestureClassifiers[command.source]?.notePhysicalHoldInteraction(source: command.source, at: inputTime)
                        self.performVSCodeStagePreviewMode(active, source: command.source)
                    }
                    return
                }
                if let command = try? VSCodeStagePreviewPlayCommand.decode(data) {
                    if let classifier = self.vsCodeModeGestureClassifiers[command.source],
                       classifier.physicalHoldContext != nil {
                        // Stale queued input has no authority over a current hold.
                        // Found by Claude Opus 5.5; fixed by GPT-6.1 Sol.
                        guard classifier.acceptsPhysicalInput(at: inputTime,
                            maxAge: VSCodeStagePreviewPlayController.leaseDuration) else { return }
                        _ = classifier.notePhysicalHoldInteraction(source: command.source, at: inputTime)
                        guard classifier.canDeliverPhysicalHold else { classifier.cancel(); return }
                        if !classifier.isStageHoldReady {
                            _ = self.keysModeActionExecutor.performPlayPause()
                            return
                        }
                    }
                    let hostReady = self.vsCodeEyesReceiptObserver.supportsContinuousStagePreview
                    let holdActive = self.activeWheelControl(for: command.source) == .vsCodeStageRange
                    let ageMs = Int((ProcessInfo.processInfo.systemUptime - inputTime) * 1000)
                    let direction = self.vsCodeStagePreviewPlay.lastDirection(for: command.source)?.rawValue ?? "none"
                    let started = self.vsCodeStagePreviewPlay.pressWheel(source: command.source, inputTime: inputTime)
                    self.log.notice("Better Git review Play wheel click from \(command.source.displayName) \(started ? "requested" : "ignored"); hostReady=\(hostReady), holdActive=\(holdActive), inputAgeMs=\(ageMs), direction=\(direction)")
                    return
                }
                if let command = NextWindowCommand.decode(data) {
                    let age = ProcessInfo.processInfo.systemUptime - inputTime
                    guard let action = command.action(inDefaultMode: self.isDefaultWheelContext(command.source),
                                                      inputAge: age) else {
                        self.gestureTrace?.record(.nextWindow, .rejected, source: command.source)
                        return
                    }
                    guard command.settle > 0 else {
                        self.performNextWindow(action, source: command.source)
                        return
                    }
                    // The delayed click still belongs to this app. Drop it if focus,
                    // mode or session changes before the chooser closes. — GPT-6.3 Astra
                    let target = NSWorkspace.shared.frontmostApplication?.processIdentifier
                    DispatchQueue.main.asyncAfter(deadline: .now() + command.settle) { [weak self] in
                        guard let self, self.mouseCommandsAllowed else { return }
                        let age = ProcessInfo.processInfo.systemUptime - inputTime
                        guard let target, NSWorkspace.shared.frontmostApplication?.processIdentifier == target,
                              let current = command.action(inDefaultMode: self.isDefaultWheelContext(command.source),
                                                           inputAge: age) else {
                            self.gestureTrace?.record(.nextWindow, .rejected, source: command.source)
                            return
                        }
                        self.performNextWindow(current, source: command.source)
                    }
                    return
                }
                if let command = try? YouTubePlaybackToggleCommand.decode(data) {
                    guard self.isDefaultWheelContext(command.source),
                          self.activeWheelControl(for: command.source) == .youtubeScrub else { return }
                    _ = self.youtubeClickController.wheelClick(
                        source: command.source, time: inputTime, speed: self.youtubeScrubHoldController
                    )
                    return
                }
                if let command = try? YouTubeVolumeModifierCommand.decode(data) {
                    self.wheelChordMonitor?.handle(command)
                    return
                }
                if let command = try? DefaultMapHintCommand.decode(data) {
                    self.defaultMapHintCoordinators[command.source]?.handleToggle(source: command.source)
                    let wasTesting = self.controlState.setupTestSource == command.source
                    self.controlState.recordButtonTest(source: command.source, inputTime: inputTime,
                        hudShown: self.defaultMapHintCoordinators[command.source]?.isShowingHint == true
                            && self.modeHUDPresenters[command.source]?.isVisible == true)
                    if wasTesting, self.controlState.setupTestPassed == command.source {
                        self.log.info("Setup button received and legend opened: \(command.source.rawValue)")
                    }
                    self.refreshStatus()
                    return
                }
                if let command = try? WandScreenshotStartCommand.decode(data) {
                    if let result=self.selectedAreaScreenshotController.handleWandStart(command) {
                        self.handleScreenshotTriggerResult(result,source:.wand)
                    }
                    return
                }
                if let command = try? SelectedAreaScreenshotCommand.decode(data) {
                    let result = self.selectedAreaScreenshotController.handlePress(
                        from: command.source
                    )
                    self.handleScreenshotTriggerResult(result, source: command.source)
                    return
                }
                if let command = try? YouTubeRewindCommand.decode(data) {
                    self.performTopLevelYouTubeRewind(from: command.source)
                    return
                }
                do {
                    // Before the gesture packets: they share one name, and
                    // this one is a setting that must not renew a held button.
                    if let command = try WandHUDAppearanceCommand.decodeIfPresent(data) {
                        self.hudAnimations = command.hudAnimations
                        self.hudTransitions = command.hudTransitions
                        self.modeHUDPresenters[.wand]?.setWandAnimations(command.hudAnimations, transitions: command.hudTransitions)
                        self.wandReviewIndicator.setWandAnimations(command.hudAnimations)
                        self.setWandUsesNewColors(command.newColors)
                        self.wandMovable = command.movable
                        self.modeHUDPresenters[.wand]?.setWandMovable(command.movable)
                        self.wandTrailIntensity = command.trailIntensity
                        self.modeHUDPresenters[.wand]?.setWandTrailIntensity(command.trailIntensity)
                        self.wandPersistentController?.setHUDAimPercent(command.aimPercent)
                        self.wandPersistentController?.nearestOnReach = command.nearestOnReach
                        self.wandSelectionController?.nearestOnReach = command.nearestOnReach
                        self.wandPersistentController?.keepFollowUpsOpen = command.keepFollowUpsOpen
                        self.smoothHUDSelection = command.smoothHUDSelection
                        self.modeHUDPresenters[.wand]?.setSmoothHUDSelection(command.smoothHUDSelection)
                        self.calmHUDScenes = command.calmHUDScenes
                        self.modeHUDPresenters[.wand]?.setCalmHUDScenes(command.calmHUDScenes)
                        self.wandHUDBackgrounds = command.hudBackgrounds
                        self.modeHUDPresenters[.wand]?.setWandHUDBackgrounds(command.hudBackgrounds)
                        self.wandNatureTrail = command.natureTrail
                        self.modeHUDPresenters[.wand]?.setWandNatureTrail(command.natureTrail)
                        self.modeHUDPresenters[.wand]?.setWandShowingFollowUps(self.wandPersistentController?.showingFollowUps == true)
                        return
                    }
                    if let command = try WandTouchHintCommand.decodeIfPresent(data) {
                        self.modeHUDPresenters[.wand]?.setWandNeedsTouch(command.needed)
                        return
                    }
                    if let command = try WandPersistentCommand.decodeIfPresent(data) {
                        WandHUDTiming.active?.command(received: inputTime)
                        self.wandPersistentController?.handle(command, received: inputTime)
                        // After the action itself, so the hint never delays it.
                        self.modeHUDPresenters[.wand]?.wandWasUsed()
                        return
                    }
                    if let command = try WandSelectionCommand.decodeIfPresent(data) {
                        WandHUDTiming.active?.command(received: inputTime)
                        self.wandSelectionController?.handle(command)
                        return
                    }
                } catch {
                    // A misbehaving receiver can stream at gyro rate; keep the
                    // log readable while still surfacing contract violations.
                    self.wandRejectedPayloadCount += 1
                    if self.wandRejectedPayloadCount == 1 || self.wandRejectedPayloadCount % 200 == 0 {
                        self.log.notice(
                            "rejected wand selection command (\(self.wandRejectedPayloadCount) total): \(error)"
                        )
                    }
                    return
                }
                if let request = WandAppSwitch(data) {
                    guard self.permission.isTrusted, !self.updatePrepared, !self.isQuitInProgress,
                          self.wandPersistentController?.isOpen == false,
                          !self.modePickerCoordinators.values.contains(where: { $0.isActive }),
                          NSEvent.pressedMouseButtons == 0,
                          CGEventSource.flagsState(.combinedSessionState)
                              .intersection([.maskShift, .maskControl, .maskAlternate, .maskCommand]).isEmpty,
                          !CGEventSource.keyState(.combinedSessionState, key: 48),
                          let active = NSWorkspace.shared.frontmostApplication, active.isActive else { return }
                    self.wandHeldKeys.switchApps(request, now: ProcessInfo.processInfo.systemUptime,
                                                frontmost: active.processIdentifier)
                    return
                }
                self.log.debug("ignored unrelated or malformed Karabiner user command")
            }
            userCommandReceiver = receiver
            if karabinerReceiverLastProblem != nil {
                log.info("Karabiner user-command receiver recovered")
            }
            karabinerReceiverLastProblem = nil
            log.info("Karabiner user-command receiver ready")
        } catch {
            let problem = String(describing: error)
            guard karabinerReceiverLastProblem != problem else { return }
            karabinerReceiverLastProblem = problem
            log.notice("Karabiner user-command receiver unavailable: \(problem)")
            MouseSource.allCases.compactMap { modeHUDPresenters[$0] }.forEach {
                $0.flashProblem("Mouse commands unavailable: \(problem)")
            }
        }
    }

    /// A plain top-level YouTube press cannot be identified until release,
    /// because any wheel input keeps the existing scrub gesture and
    /// must suppress this single −5-second action.
    private func performTopLevelYouTubeRewind(from source: MouseSource) {
        guard mouseCommandsAllowed else { return }
        guard isDefaultWheelContext(source) else {
            log.notice("ignored delayed top-level YouTube rewind during a mode")
            return
        }
        let feedback: ModeHUDFeedback
        switch modeUtilityActionExecutor.perform(.rewindYouTubeFiveSeconds, source: source) {
        case .success:
            feedback = ModeHUDFeedback(
                message: "YouTube −5 sec requested",
                tone: .informational
            )
            log.info("YouTube −5 sec requested from top-level " + source.displayName)
        case .failure:
            explainBlockedAction(source, "Couldn’t request a five-second rewind. Check Agent Flow Bridge.")
            return
        }
        if source == .wand, modePickerCoordinators[source]?.isWandHome == true {
            modeHUDPresenters[source]?.flashFeedback(feedback)
        } else {
            defaultMapHintCoordinators[source]?.flashActionFeedback(source: source, feedback: feedback)
        }
    }

    private func performTopLevelForward(from source: MouseSource) {
        guard isDefaultWheelContext(source) else {
            log.notice("ignored delayed top-level Forward during a mode")
            return
        }
        switch forwardNavigationActionExecutor.perform() {
        case .success:
            log.info("ordinary Forward click posted from top-level " + source.displayName)
        case .failure(.accessibilityPermissionMissing):
            explainBlockedAction(source, "Allow Agentic Mouse in Accessibility to use Forward.")
        case .failure(.inputBlocked):
            break
        case .failure(.eventCreationFailed):
            explainBlockedAction(source, "Couldn’t send Forward. Try using the app’s Forward button.")
        }
    }

    private func handleScreenshotTriggerResult(
        _ result: SelectedAreaScreenshotController.TriggerResult,
        source: MouseSource
    ) {
        switch result {
        case .started:
            log.info("selected-area screenshot started from \(source.displayName)")
        case .cancelled:
            log.info("selected-area screenshot cancelled from \(source.displayName)")
        case .pasteQueued:
            log.info("screenshot paste queued until the saved image is available")
            defaultMapHintCoordinators[source]?.flashActionFeedback(
                source: source,
                feedback: ModeHUDFeedback(
                    message: "Paste queued",
                    tone: .informational
                )
            )
        case .pasted:
            log.info("screenshot paste shortcut sent from \(source.displayName)")
            defaultMapHintCoordinators[source]?.flashActionFeedback(
                source: source,
                feedback: ModeHUDFeedback(
                    message: "Paste screenshot sent",
                    tone: .informational
                )
            )
        case .blocked:
            log.notice("screenshot request blocked by session")
        case .failed(let message):
            log.notice("selected-area screenshot unavailable: \(message)")
            explainBlockedAction(source, message)
        }
    }

    private func startRuntimeHealthMonitor() {
        runtimeHealthMonitor?.stop()
        let monitor = RuntimeHealthMonitor(
            scheduler: DispatchTickScheduler(),
            interval: 2
        ) { [weak self] in
            guard let self else { return }
            if self.userCommandReceiver?.isHealthy != true {
                self.startKarabinerUserCommands()
            }
            if self.wheelChordMonitor?.isRunning != true {
                self.startWheelChordMonitor()
            }
            self.sessionSecurityController?.ensureUnlockProofMonitoring()
            // Reuse the existing health heartbeat; lighting SDK availability
            // must not decide whether the physical mouse's HUD can exist.
            let corsairPresent = CorsairDevicePresence.isPresent()
            if corsairPresent != self.corsairHardwarePresent {
                self.corsairHardwarePresent = corsairPresent
                if !corsairPresent {
                    self.defaultMapHintCoordinators[.corsair]?.cancel()
                    self.vsCodeModeGestureClassifiers[.corsair]?.cancel()
                    self.wheelChordMonitor?.clear(source: .corsair)
                }
                self.refreshStatus()
            }
        }
        runtimeHealthMonitor = monitor
        monitor.start()
    }

    // MARK: - Multi-tap

    private func startMultiTap(excluding excludedIdentifiers: Set<String> = []) {
        guard configuration.multiTap.enabled else {
            log.info("multi-tap is disabled in the configuration")
            return
        }
        for source in MouseSource.allCases {
            guard let hud = keypadHUDPresenters[source] else { continue }

            let resolver = AccessibilityTextTargetResolver(
                permission: permission,
                log: Log(category: "target-\(source.rawValue)", sink: logSink)
            )
            targetResolvers[source] = resolver

            let engine = MultiTapEngine(
                keymap: .modesKeypad(for: source),
                configuration: configuration.multiTap.engineConfiguration
            )
            let transport = KarabinerModeInputTransport()
            modeInputTransports[source] = transport

            let coordinator = MultiTapCoordinator(
                engine: engine,
                transport: transport,
                textOutput: CGEventTextOutput(
                    permission: permission,
                    targetResolver: resolver,
                    log: Log(category: "text-\(source.rawValue)", sink: logSink)
                ),
                targetResolver: resolver,
                permission: permission,
                hud: hud,
                clock: SystemMonotonicClock(),
                scheduler: DispatchTickScheduler(),
                log: Log(category: "multitap-\(source.rawValue)", sink: logSink),
                entryAllowed: { [weak self] in
                    guard let picker = self?.modePickerCoordinators[source] else { return false }
                    return picker.isActive && (picker.page == .keys || picker.page == .keypad)
                },
                // Runtime Keypad enters through the Modes journey but always exits
                // on the shared physical cell 10. Keep the text engine's safety
                // toggle aligned with that generated universal exit.
                toggleKey: .k10,
                autoExitAfterIdle: configuration.multiTap.autoExitAfterIdle,
                toggleDebounce: configuration.multiTap.toggleDebounce
            )
            transport.delegate = coordinator

            coordinator.onModeChange = { [weak self] _ in self?.refreshStatus() }
            coordinator.onEntryRefused = { [weak self] reasons in
                self?.log.notice(
                    "\(source.displayName) entry refused: \(reasons.joined(separator: " | "))"
                )
                self?.refreshStatus()
            }
            coordinator.onExit = { [weak self] _ in
                guard let self else { return }
                if self.modePickerCoordinators[source]?.isActive == true,
                   self.modePickerCoordinators[source]?.page == .keypad {
                    self.modePickerCoordinators[source]?.exit(reason: .userRequested)
                }
                self.refreshStatus()
            }

            multiTapCoordinators[source] = coordinator
            do {
                try transport.start()
                log.info("\(source.displayName) keypad mode ready — open Keys and choose cell 6")
            } catch {
                log.notice(
                    "\(source.displayName) input transport unavailable: "
                        + MultiTapCoordinator.describe(error)
                )
            }
        }

    }

    private func startFocusMonitoring() {
        // One observer serves both target-anchored Keypad safety and the live
        // frontmost-app HUD. Replacing it avoids duplicate app-change delivery.
        focusMonitor?.stop()
        let monitor = WorkspaceFocusMonitor()
        monitor.onFocusChange = { [weak self] in
            guard let self else { return }
            self.wandVSCodeHistory.contextDidChange()
            self.multiTapCoordinators.values.forEach { $0.handleFocusChange() }
            self.vsCodeModeGestureClassifiers.values.forEach { $0.cancel() } // Leaving VS Code during a held button can strand its release in another mode; never reuse that press on return. (Codex task: 01a039f7-873c-7c30-b3dc-af8a6724ace5)
            for source in MouseSource.allCases
                where self.vsCodeStagePreviewModifier.isActive(for: source)
                    || self.activeWheelControl(for: source) == .vsCodeStageRange {
                self.wheelChordMonitor?.clear(source: source)
            } // Focus loss must also clear a Default-layer latch before its owner releases.
            let context = self.currentFrontmostAppModeContext()
            for (source, coordinator) in self.modePickerCoordinators {
                if coordinator.followsFrontmostApp,
                   coordinator.appSpecificTarget == .chrome,
                   context.target != .chrome {
                    self.chromeYouTubeSpeedHoldController.cancel(source: source)
                }
                coordinator.updateFrontmostApp(context)
            }
            self.defaultMapHintCoordinators.values.forEach { $0.refresh() }
        }
        monitor.start()
        focusMonitor = monitor
    }

    private func currentFrontmostAppModeContext() -> FrontmostAppModeContext {
        guard let application = NSWorkspace.shared.frontmostApplication,
              application.processIdentifier != ProcessInfo.processInfo.processIdentifier
        else {
            return FrontmostAppModeContext(
                target: nil,
                displayName: "No frontmost app",
                bundleIdentifier: nil
            )
        }
        let bundleIdentifier = application.bundleIdentifier
        let backdrop = ModeHUDAppBackdrop(
            bundleIdentifier: bundleIdentifier,
            applicationPath: application.bundleURL?.path
        )
        return FrontmostAppModeContext(
            target: AppSpecificTarget.target(forBundleIdentifier: bundleIdentifier),
            displayName: application.localizedName ?? bundleIdentifier ?? "Current app",
            bundleIdentifier: bundleIdentifier,
            applicationPath: application.bundleURL?.path,
            iconAccent: backdrop.flatMap { appIconProvider.accent(for: $0) }
        )
    }

    private func appSpecificDefinition(
        for target: AppSpecificTarget
    ) -> AppSpecificModeDefinition {
        let accent = ModeHUDAppBackdrop(bundleIdentifier: target.bundleIdentifier)
            .flatMap { appIconProvider.accent(for: $0) }
        return target.definition(iconAccent: accent)
    }

    private func appSelectorDefinition() -> AppSpecificModeDefinition {
        AppSpecificMode.selectorDefinition { [weak self] target in
            self?.appSpecificDefinition(for: target).accent ?? target.accent
        }
    }

    private func makeTransport(excluding excludedIdentifiers: Set<String> = []) -> InputTransport? {
        switch configuration.input.transport {
        case .icueMacroKey:
            let selection = refreshSelectedDevice(excluding: excludedIdentifiers)
            guard let device = selection.device else {
                log.notice(selection.explanation)
                return nil
            }
            selectedDevice = device
            let transport = ICUEMacroKeyTransport(
                session: ICUESession.shared,
                deviceIdentifier: device.identifier,
                expectedMacroKeys: configuration.input.gridMacroKeys,
                log: Log(category: "input", sink: logSink)
            )
            macroKeyTransport = transport
            return transport

        case .cgEventTap:
            guard let bindings = configuration.input.fallbackLogicalBindings,
                  let toggleKey = MultiTapKey(rawValue: configuration.input.toggleKey),
                  let toggleBinding = bindings.first(where: { $0.value == toggleKey })?.key
            else {
                log.error("cgEventTap transport selected but fallbackBindings is not an exact, unique k1...k12 map")
                return nil
            }
            return CGEventTapInputTransport(
                logicalKeyByBinding: bindings,
                alwaysInterceptedBindings: [toggleBinding],
                permission: permission,
                log: Log(category: "input", sink: logSink)
            )
        }
    }

    /// (Re)builds the input stack against the device iCUE has just told us about.
    ///
    /// This is also the *first* time the stack can be built on a cold launch:
    /// `applicationDidFinishLaunching` runs before `CorsairConnect` has
    /// completed, so no device is selectable yet and `startMultiTap()` bails out
    /// early. The session-connected callback is what actually gets multi-tap
    /// running, so this must not require a coordinator to already exist.
    private func restartMacroKeyTransport(excluding excludedIdentifiers: Set<String> = []) {
        // Multi-tap now receives both mice through the exact-device Karabiner
        // mode stream. iCUE reconnects must not rebuild or duplicate it.
        _ = excludedIdentifiers
    }

    private func toggleMode() {
        guard mouseCommandsAllowed else { return }
        let active = modePickerCoordinators.filter { $0.value.isActive }
        if !active.isEmpty {
            active.values.forEach { $0.exit(reason: .userRequested) }
            return
        }
        modePickerCoordinators[.corsair]?.enter(source: .corsair)
    }

    // MARK: - Stored Keys password

    private func promptToStoreKeysPassword() {
        guard mouseCommandsAllowed else { return }
        let field = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 320, height: 24))
        field.placeholderString = "Password"

        let alert = NSAlert()
        alert.messageText = "Set Utility password"
        alert.informativeText = "Stored only in this Mac's Keychain. Utility cell 7 types it directly without using the clipboard."
        alert.accessoryView = field
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.buttons.first?.isEnabled = false
        let changeObserver = NotificationCenter.default.addObserver(
            forName: NSControl.textDidChangeNotification, object: field, queue: .main
        ) { [weak alert, weak field] _ in
            MainActor.assumeIsolated { alert?.buttons.first?.isEnabled = field?.stringValue.isEmpty == false }
        }
        presentControlAlert(alert) { [weak self] response in
            NotificationCenter.default.removeObserver(changeObserver)
            defer { field.stringValue = "" }
            guard response == .alertFirstButtonReturn, !field.stringValue.isEmpty,
                  self?.mouseCommandsAllowed == true else { return }
            if case .failure = StoredPasswordKeychain.save(field.stringValue) {
                self?.showPasswordStorageProblem("Keychain could not save the password.")
            }
            self?.refreshStatus()
        }
    }

    private func confirmClearKeysPassword() {
        guard mouseCommandsAllowed else { return }
        let alert = NSAlert()
        alert.messageText = "Clear Utility password?"
        alert.informativeText = "This removes the device-local Keychain item."
        alert.addButton(withTitle: "Clear")
        alert.addButton(withTitle: "Cancel")
        presentControlAlert(alert) { [weak self] response in
            guard response == .alertFirstButtonReturn, self?.mouseCommandsAllowed == true else { return }
            if case .failure = StoredPasswordKeychain.clear() {
                self?.showPasswordStorageProblem("Keychain could not clear the password.")
            }
            self?.refreshStatus()
        }
    }

    private func presentControlAlert(_ alert: NSAlert, completion: @escaping (NSApplication.ModalResponse) -> Void) {
        if let window = controlWindow.window, window.isVisible {
            alert.beginSheetModal(for: window, completionHandler: completion)
        } else {
            completion(alert.runModal())
        }
    }

    private func showPasswordStorageProblem(_ message: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Utility password unavailable"
        alert.informativeText = message
        alert.runModal()
    }

    // MARK: - Status

    private func acceptsWandGesture(_ app: AppSpecificTarget) -> pid_t? {
        guard mouseCommandsAllowed, permission.isTrusted, !wandHeldKeys.hasHeldKey,
              !isQuitInProgress, !updatePrepared,
              !modePickerCoordinators.contains(where: { $0.key != .wand && $0.value.isActive }),
              NSEvent.modifierFlags.intersection([.shift, .control, .option, .command]).isEmpty,
              let active = NSWorkspace.shared.frontmostApplication, active.isActive,
              AppSpecificTarget.target(forBundleIdentifier: active.bundleIdentifier) == app else { return nil }
        return active.processIdentifier
    }

    @objc private func workspaceAppActivated(_ notification: Notification) {
        wandPersistentController?.cancelAppGestures()
        // As in Menu Bar Dock, use the activation itself. Reading frontmost
        // again at this point can still return the app we just left.
        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        appIconProvider.rememberForSwitcher(app)
        // If the HUD is still open, a tap would now go somewhere else.
        modeHUDPresenters[.wand]?.endSwitchPreview()
        refreshKeyboardScroll()
    }

    @objc private func refreshKeyboardScroll() {
        keyboardScroll.update(allowed: mouseCommandsAllowed && !isQuitInProgress
            && !updatePrepared && !intentionalQuitDisarmed && permission.isTrusted)
    }

    private func refreshStatus() {
        refreshKeyboardScroll()
        if controlWindow.window?.isVisible == true { refreshSetup() }
        updater?.resumeIfIdle()
        if mouseCommandsAllowed, let saved = UserDefaults.standard.stringArray(forKey: Self.updateLegendsKey),
           !updatePrepared, !defaultMapHintCoordinators.isEmpty {
            UserDefaults.standard.removeObject(forKey: Self.updateLegendsKey)
            for value in saved {
                if let source = MouseSource(rawValue: value) {
                    defaultMapHintCoordinators[source]?.restoreAfterMode(source: source)
                }
            }
        }
        var warnings = configurationWarnings
        if !mouseCommandsAllowed {
            warnings.insert(
                "Mouse commands are disabled until the macOS user session is active.",
                at: 0
            )
        }
        if configuration.multiTap.enabled, !permission.isTrusted {
            warnings.insert("Accessibility permission is required for multi-tap mode.", at: 0)
        }
        if let selection = lightingController?.lastSelection, selection.device == nil {
            warnings.append(selection.explanation)
        }

        warnings = warnings.map { LogRedaction.redact($0) }
        var snapshot = AgenticMouseControlSnapshot()
        snapshot.setup = controlState.snapshot.setup
        snapshot.sessionReady = mouseCommandsAllowed
        snapshot.sessionLeaseFailed = sessionSecurityController?.leaseFailed == true
        snapshot.accessibilityGranted = permission.isTrusted
        snapshot.commandsReady = userCommandReceiver?.isHealthy == true
        snapshot.wheelReady = wheelChordMonitor?.isRunning == true
        snapshot.corsairConnected = corsairHardwarePresent
        snapshot.corsairButtonTransportReady = corsairButtonTransportReady
        snapshot.razerConnected = razerRecoveryMonitor?.isPresent == true
        snapshot.recovery = launchAtLoginState
        snapshot.hasLaunchAtLogin = launchAtLoginController.hasLaunchAtLogin
        snapshot.isChangingLogin = launchAtLoginController.isChanging || isQuitInProgress || updatePrepared
        snapshot.icueInstalled = setupICUEInstalled
        switch ICUESession.shared.state {
        case .connected: snapshot.icue = "Connected"
        case .connecting: snapshot.icue = "Connecting…"
        case .closed: snapshot.icue = "Not connected"
        case .timedOut: snapshot.icue = "Not responding"
        case .connectionRefused: snapshot.icue = "SDK access off"
        case .connectionLost: snapshot.icue = "Disconnected"
        }
        snapshot.passwordConfigured = StoredPasswordKeychain.isConfigured
        snapshot.hasVSCodeTapNavigation = vsCodeNavigationPreferences.hasTapNavigation
        snapshot.keyboardScroll = keyboardScroll.options
        snapshot.keyboardScrollUnavailable = keyboardScroll.unavailable
        snapshot.stayRecovery = stayRecoveryAuthorization?.rawValue ?? "Checking…"
        snapshot.hasStayRecoveryPermission = stayRecoveryAuthorization == .ready
        switch stayRecoveryAuthorization {
        case .denied: snapshot.stayRecoverySetupTitle = "Open Settings"
        case .unavailable:
            snapshot.stayRecoverySetupTitle = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.cordlessdog.Stay") == nil ? "Get Stay" : "Open Stay"
        case .ready, .permission, .busy, nil: snapshot.stayRecoverySetupTitle = "Set up…"
        }
        snapshot.corsairLegend = defaultMapHintCoordinators[.corsair]?.isShowingHint == true
        snapshot.razerLegend = defaultMapHintCoordinators[.razer]?.isShowingHint == true
        snapshot.corsairMode = modePickerCoordinators[.corsair]?.activeModeTitle
        snapshot.razerMode = modePickerCoordinators[.razer]?.activeModeTitle
        snapshot.corsairAccent = modePickerCoordinators[.corsair]?.activeModeAccent
        snapshot.razerAccent = modePickerCoordinators[.razer]?.activeModeAccent
        snapshot.warnings = warnings
        controlState.snapshot = snapshot
        NSApp.dockTile.badgeLabel = snapshot.health == .unavailable ? "!" : nil
        statusItem?.update(
            StatusItemController.Status(
                isModeActive: multiTapCoordinators.values.contains(where: { $0.isActive })
                    || (colorProofCoordinator?.isActive ?? false)
                    || modePickerCoordinators.values.contains(where: { $0.isActive }),
                activeModeName: activeModeSummary(),
                multiTapEnabled: configuration.multiTap.enabled,
                accessibilityGranted: permission.isTrusted,
                keysPasswordConfigured: StoredPasswordKeychain.isConfigured,
                launchAtLoginState: launchAtLoginState,
                icueState: ICUESession.shared.state.explanation,
                deviceDescription: (lightingController?.device ?? selectedDevice?.summary)
                    .map { "\($0.model) · \($0.ledCount) LEDs" },
                warnings: warnings
            )
        )
    }

    private func activeModeSummary() -> String? {
        let active = MouseSource.allCases.compactMap { source -> String? in
            guard let coordinator = modePickerCoordinators[source], coordinator.isActive else {
                return nil
            }
            let name: String
            switch coordinator.page {
            case .modes: name = "Utility"
            case .extraUtilities: name = "Extra Utilities"
            case .keypad: name = "Keypad"
            case .appSelector: name = "Choose app"
            case .appSpecific: name = "App-specific"
            case .chromeWebsites: name = "Chrome websites"
            case .keys: name = "Keys"
            }
            return "\(source.displayName) \(name)"
        }
        if !active.isEmpty { return active.joined(separator: " + ") }
        if colorProofCoordinator?.isActive == true { return "Colour proof" }
        if multiTapCoordinators.values.contains(where: { $0.isActive }) { return "Keypad mode" }
        return nil
    }
}
