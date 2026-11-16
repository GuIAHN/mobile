import Flutter
import GoogleMaps
import UIKit
#if META_APP_EVENTS_RELEASE || (DEBUG && canImport(FBSDKCoreKit))
import FBSDKCoreKit
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  #if META_APP_EVENTS_RELEASE || (DEBUG && canImport(FBSDKCoreKit))
  private var metaAppEventsChannel: FlutterMethodChannel?
  private var didStartMetaAppEvents = false
  private var metaActivationObserver: NSObjectProtocol?
  private var metaStartResults: [FlutterResult] = []
  #endif

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    guard let mapsApiKey = Bundle.main.object(forInfoDictionaryKey: "GOOGLE_MAPS_API_KEY") as? String,
          !mapsApiKey.isEmpty,
          mapsApiKey != "$(GOOGLE_MAPS_API_KEY)" else {
      fatalError("GOOGLE_MAPS_API_KEY is missing. Configure ios/Flutter/GoogleMapsSecrets.xcconfig")
    }
    GMSServices.provideAPIKey(mapsApiKey)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    #if META_APP_EVENTS_RELEASE || (DEBUG && canImport(FBSDKCoreKit))
    let channel = FlutterMethodChannel(
      name: "com.guiahn.automotriz/meta_app_events_test",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "start" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let self = self else {
        result(false)
        return
      }

      #if META_APP_EVENTS_RELEASE
      // Release never accepts changed credentials over the diagnostic channel.
      guard let appID = self.metaReleaseAppID, self.hasMetaReleaseClientToken else {
        result(false)
        return
      }
      self.startMetaAppEvents(appID: appID, testClientToken: nil, result: result)
      #else
      guard let arguments = call.arguments as? [String: String],
            let appID = arguments["appId"], !appID.isEmpty,
            appID.utf8.allSatisfy({ (48...57).contains($0) }),
            let clientToken = arguments["clientToken"], !clientToken.isEmpty else {
        result(false)
        return
      }
      self.startMetaAppEvents(appID: appID, testClientToken: clientToken, result: result)
      #endif
    }
    metaAppEventsChannel = channel
    #endif
  }

  #if META_APP_EVENTS_RELEASE
  private var metaReleaseAppID: String? {
    guard Bundle.main.object(forInfoDictionaryKey: "META_APP_EVENTS_PROD") as? String == "true",
          let appID = Bundle.main.object(forInfoDictionaryKey: "FacebookAppID") as? String,
          appID == "1478798180883312" else {
      return nil
    }
    return appID
  }

  private var hasMetaReleaseClientToken: Bool {
    guard let rawToken = Bundle.main.object(forInfoDictionaryKey: "FacebookClientToken") as? String else {
      return false
    }
    let token = rawToken.trimmingCharacters(in: .whitespacesAndNewlines)
    return !token.isEmpty && !token.contains("$(")
  }

  private func recordFirstMetaOpen(appID: String) {
    let fileManager = FileManager.default
    guard let support = try? fileManager.url(
      for: .applicationSupportDirectory,
      in: .userDomainMask,
      appropriateFor: nil,
      create: true
    ) else { return }

    let marker = support.appendingPathComponent("meta-first-open-\(appID)", isDirectory: false)
    let appEvents = FBSDKCoreKit.AppEvents.shared
    guard !fileManager.fileExists(atPath: marker.path) else {
      // Retry any event previously queued by the SDK without manufacturing a second first open.
      appEvents.flush()
      return
    }

    // v19 sends the SDK-managed install and schedules Meta's standard activation via activateApp().
    // Do not separately log fb_mobile_activate_app, which would duplicate that activation.
    appEvents.activateApp()
    DispatchQueue.main.async {
      appEvents.flush()
      // This only records that the event was queued, not that the server received it.
      if fileManager.createFile(atPath: marker.path, contents: Data()) {
        var localMarker = marker
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? localMarker.setResourceValues(values)
      }
    }
  }
  #endif

  #if META_APP_EVENTS_RELEASE || (DEBUG && canImport(FBSDKCoreKit))
  private func startMetaAppEvents(appID: String, testClientToken: String?, result: @escaping FlutterResult) {
    if didStartMetaAppEvents {
      result(true)
      return
    }
    metaStartResults.append(result)
    guard metaStartResults.count == 1 else { return }

    if UIApplication.shared.applicationState == .active {
      activateMetaAppEvents(appID: appID, testClientToken: testClientToken)
    } else {
      metaActivationObserver = NotificationCenter.default.addObserver(
        forName: UIApplication.didBecomeActiveNotification,
        object: nil,
        queue: .main
      ) { [weak self] _ in
        self?.activateMetaAppEvents(appID: appID, testClientToken: testClientToken)
      }
    }
  }

  private func activateMetaAppEvents(appID: String, testClientToken: String?) {
    guard !didStartMetaAppEvents else { return }
    didStartMetaAppEvents = true
    if let observer = metaActivationObserver {
      NotificationCenter.default.removeObserver(observer)
      metaActivationObserver = nil
    }

    #if META_APP_EVENTS_RELEASE
    // Credentials come from the build settings. No IDFA, automatic event logging, or ATT prompt.
    FBSDKCoreKit.ApplicationDelegate.shared.application(
      UIApplication.shared,
      didFinishLaunchingWithOptions: nil
    )
    FBSDKCoreKit.Settings.shared.isEventDataUsageLimited = true
    recordFirstMetaOpen(appID: appID)
    #else
    // Debug arrives after launch and uses explicitly provided test credentials.
    FBSDKCoreKit.ApplicationDelegate.shared.initializeSDK()
    FBSDKCoreKit.Settings.shared.clientToken = testClientToken
    FBSDKCoreKit.Settings.shared.appID = appID

    // The SDK sends its deduplicated install and the standard activation, not custom events.
    FBSDKCoreKit.AppEvents.shared.activateApp()
    FBSDKCoreKit.AppEvents.shared.flush()
    #endif

    let results = metaStartResults
    metaStartResults.removeAll()
    results.forEach { $0(true) }
  }
  #endif
}
