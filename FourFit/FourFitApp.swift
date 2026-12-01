import SwiftUI
import CoreLocation

@main
struct FourFitApp: App {
    var body: some Scene {
        WindowGroup { Dashboard().preferredColorScheme(.dark) }
    }
}

final class SessionTracker: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    @Published var fix: CLLocation?
    @Published var centre: CLLocation?
    @Published var active = false
    @Published var inside = false
    @Published var seconds: Double = 0
    @Published var status = "Request location to begin"
    @Published var radius: Double = 100
    @Published var events: [String] = []
    private var previous: CLLocation?
    private var previousInside = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = kCLDistanceFilterNone
        manager.pausesLocationUpdatesAutomatically = false
    }

    func locate() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        } else { status = "Enable location in Settings" }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if !active && (manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways) {
            manager.requestLocation()
        }
        if active && (manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted) {
            stop()
            status = "Location permission lost"
        }
    }

    func setCentre() {
        guard let fix, valid(fix), abs(fix.timestamp.timeIntervalSinceNow) < 20 else {
            status = "Get a fresh accurate location first"; return
        }
        centre = fix
        status = "Test location saved"
    }

    func start() {
        guard let centre, let fix, valid(fix), abs(fix.timestamp.timeIntervalSinceNow) < 20,
              fix.distance(from: centre) + fix.horizontalAccuracy <= radius,
              manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways else {
            status = "Refresh GPS while inside the approved location"; return
        }
        seconds = 0; previous = nil; previousInside = false; inside = false; active = true
        log("Session started")
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.startUpdatingLocation()
    }

    func stop() {
        manager.stopUpdatingLocation()
        manager.allowsBackgroundLocationUpdates = false
        active = false; inside = false; previous = nil; previousInside = false
        status = "Test session ended"
        log("Session ended")
    }

    private func valid(_ location: CLLocation) -> Bool {
        location.horizontalAccuracy >= 0 && location.horizontalAccuracy <= 35
    }

    private func log(_ message: String) {
        events.insert(Date().formatted(date: .omitted, time: .standard) + " · " + message, at: 0)
        if events.count > 100 { events.removeLast() }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        for location in locations.sorted(by: { $0.timestamp < $1.timestamp }) {
            fix = location
            guard active, let centre else { status = valid(location) ? "GPS ready" : "Waiting for accuracy"; continue }
            guard abs(location.timestamp.timeIntervalSinceNow) < 30 else { continue }
            if let previous, location.timestamp <= previous.timestamp { continue }
            let good = valid(location) && location.distance(from: centre) + location.horizontalAccuracy <= radius
            if let previous, previousInside && good {
                let interval = location.timestamp.timeIntervalSince(previous.timestamp)
                if interval > 0 && interval <= 15 { seconds += interval }
                else if interval > 15 { log("GPS gap — time not counted") }
            }
            if good != inside { log(good ? "Inside — tracking" : "Outside or uncertain — paused") }
            inside = good
            previous = location; previousInside = good
            status = good ? "Inside approved area" : "Paused — outside or inaccurate GPS"
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        previous = nil; previousInside = false; inside = false
        status = "GPS unavailable — time not counted"
        log(status)
    }
}

struct Dashboard: View {
    @StateObject private var tracker = SessionTracker()
    private let lime = Color(red: 0.78, green: 0.98, blue: 0.40)
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("4fit.").font(.system(size: 48, weight: .black)).foregroundStyle(lime)
                Text("Get fit or forfeit.").font(.title2.bold())
                Text("GPS prototype • no real stakes").foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 12) {
                    Text(tracker.status).font(.headline)
                    Text(Duration.seconds(Int(tracker.seconds)).formatted(.time(pattern: .hourMinuteSecond)))
                        .font(.system(size: 46, weight: .bold, design: .monospaced))
                    Text("Verified test time").foregroundStyle(.secondary)
                    if let fix = tracker.fix {
                        Text("GPS accuracy: \(Int(fix.horizontalAccuracy)) m")
                        if let centre = tracker.centre { Text("Distance from centre: \(Int(fix.distance(from: centre))) m") }
                    }
                    if tracker.active {
                        Button("End test session") { tracker.stop() }.buttonStyle(.borderedProminent)
                    } else {
                        Button("Refresh GPS") { tracker.locate() }.buttonStyle(.bordered)
                        Button("Use current position as test location") { tracker.setCentre() }.buttonStyle(.bordered)
                        Text("Radius: \(Int(tracker.radius)) m")
                        Slider(value: $tracker.radius, in: 50...300, step: 10)
                        Button("Start test session") { tracker.start() }.buttonStyle(.borderedProminent)
                            .disabled(tracker.centre == nil)
                    }
                }.padding().frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 20))
                Text("Session log").font(.headline)
                ForEach(Array(tracker.events.enumerated()), id: \.offset) { entry in
                    Text(entry.element).font(.caption).foregroundStyle(.secondary)
                }
                Text("Test only: keep the app running, lock your phone, then return to check verified time. No location is uploaded.").font(.footnote).foregroundStyle(.secondary)
            }.padding(24)
        }.tint(lime).background(Color(red: 0.06, green: 0.07, blue: 0.06).ignoresSafeArea())
    }
}
