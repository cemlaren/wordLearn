
import SwiftData
import SwiftUI
import GoogleMobileAds

@main
struct wordlearnApp: App {
    init() {
            MobileAds.shared.start(completionHandler: nil)
        }
    var body: some Scene {
        
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: WordModel.self)
    }
}

func checkAndRequestNotificationPermission(completion: @escaping (Bool) -> Void) {
    let center = UNUserNotificationCenter.current()
    center.getNotificationSettings { settings in
        switch settings.authorizationStatus {
        case .notDetermined:
            center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
                DispatchQueue.main.async { completion(granted) }
            }
        case .authorized, .provisional, .ephemeral:
            DispatchQueue.main.async { completion(true) }
        case .denied:
            DispatchQueue.main.async { completion(false) }
        @unknown default:
            DispatchQueue.main.async { completion(false) }
        }
    }
}
