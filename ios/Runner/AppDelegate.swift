import Flutter
import UIKit
import UserNotifications
import AVFoundation
import AudioToolbox

@main
@objc class AppDelegate: FlutterAppDelegate {

  // MARK: - Properties
  private var audioPlayer: AVAudioPlayer?
  private var flutterChannel: FlutterMethodChannel?

  // MARK: - Application Lifecycle

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    // Set self as the UNUserNotificationCenter delegate so notifications
    // are presented even when the app is in the foreground.
    UNUserNotificationCenter.current().delegate = self

    // Wire up the MethodChannel that mirrors the Android 'com.dose_mate/alarm' channel.
    // All Android-only features (foreground service, WakeLock, overlay) are no-ops here.
    if let controller = window?.rootViewController as? FlutterViewController {
      flutterChannel = FlutterMethodChannel(
        name: "com.dose_mate/alarm",
        binaryMessenger: controller.binaryMessenger
      )
      flutterChannel?.setMethodCallHandler(handleAlarmMethodCall)
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // MARK: - Method Channel Handler

  private func handleAlarmMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {

    // ── Alarm Sound ────────────────────────────────────────────────────────────
    case "playAlarm":
      playAlarmSound()
      result(true)

    case "stopAlarm", "silenceAlarm":
      stopAlarmSound()
      result(true)

    // ── Snooze (stop sound; scheduling handled in Dart) ────────────────────────
    case "snoozeAlarm":
      stopAlarmSound()
      result(true)

    // ── Android-only service methods — no-op on iOS ────────────────────────────
    case "startService", "stopService", "updateNextAlarmTime":
      result(true)

    // ── Permissions — iOS doesn't need overlay or full-screen-intent ──────────
    case "hasOverlayPermission":
      result(true)

    case "requestOverlayPermission",
         "requestExactAlarm",
         "requestFullScreenIntent":
      result(true)

    // ── Settings — open iOS Settings app ──────────────────────────────────────
    case "openBatterySettings", "openAutostartSettings":
      openAppSettings()
      result(true)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Audio Helpers

  /// Plays the alarm sound on iOS using AVAudioPlayer.
  /// Tries a bundled `alarm_sound.caf` first; falls back to the system vibrate.
  private func playAlarmSound() {
    configureAudioSession()

    if let soundURL = Bundle.main.url(forResource: "alarm_sound", withExtension: "caf") {
      do {
        audioPlayer = try AVAudioPlayer(contentsOf: soundURL)
        audioPlayer?.numberOfLoops = -1 // loop until silenced
        audioPlayer?.prepareToPlay()
        audioPlayer?.play()
        return
      } catch {
        print("DoseMateAlarm: AVAudioPlayer init failed – \(error.localizedDescription)")
      }
    }

    // Fallback: vibrate + system sound (works on devices, no-op on Simulator)
    AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
  }

  /// Stops any playing alarm audio and deactivates the audio session.
  private func stopAlarmSound() {
    audioPlayer?.stop()
    audioPlayer = nil
    do {
      try AVAudioSession.sharedInstance().setActive(false,
          options: .notifyOthersOnDeactivation)
    } catch {
      print("DoseMateAlarm: AVAudioSession deactivation error – \(error.localizedDescription)")
    }
  }

  /// Configures the shared AVAudioSession for alarm playback (bypasses silent mode).
  private func configureAudioSession() {
    do {
      try AVAudioSession.sharedInstance().setCategory(
        .playback,
        mode: .default,
        options: []
      )
      try AVAudioSession.sharedInstance().setActive(true)
    } catch {
      print("DoseMateAlarm: AVAudioSession setup error – \(error.localizedDescription)")
    }
  }

  // MARK: - Settings Helper

  private func openAppSettings() {
    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
    if UIApplication.shared.canOpenURL(url) {
      UIApplication.shared.open(url)
    }
  }

  // MARK: - UNUserNotificationCenterDelegate

  /// Show notification banner + sound even while app is in the foreground.
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if #available(iOS 14.0, *) {
      completionHandler([.badge, .sound, .banner, .list])
    } else {
      completionHandler([.badge, .sound, .alert])
    }
  }

  /// Forward notification tap to flutter_local_notifications plugin.
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    super.userNotificationCenter(center, didReceive: response,
                                  withCompletionHandler: completionHandler)
  }
}
