import Foundation
import CoreLocation

final class LocationGPSEngine: NSObject, CLLocationManagerDelegate {
    struct GPSUpdate {
        let latitude: Double
        let longitude: Double
        let accuracy: Double
        let stepM: Double
        let smoothedSpeedKmh: Double
        let timestamp: Date
    }

    private struct BufferedPoint {
        let timestampSec: TimeInterval
        let lat: Double
        let lon: Double
    }

    private let locationManager = CLLocationManager()
    private var gpsBuffer: [BufferedPoint] = []
    private var smoothedSpeedKmh: Double = 0
    private var isUpdating = false

    var onUpdate: ((GPSUpdate) -> Void)?
    var onStatusChange: ((String, Bool) -> Void)?

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        locationManager.activityType = .fitness
        locationManager.distanceFilter = kCLDistanceFilterNone
        locationManager.pausesLocationUpdatesAutomatically = false
    }

    func requestPermissionAndStart() {
        let status = locationManager.authorizationStatus
        switch status {
        case .notDetermined:
            onStatusChange?("GPS: 請求權限", false)
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse:
            startUpdates()
            locationManager.requestAlwaysAuthorization()
        case .authorizedAlways:
            startUpdates()
        case .denied, .restricted:
            onStatusChange?("GPS: 未授權", false)
        @unknown default:
            locationManager.requestWhenInUseAuthorization()
        }
    }

    func startUpdates() {
        guard !isUpdating else { return }
        isUpdating = true
        enableBackgroundLocationIfSupported()
        locationManager.startUpdatingLocation()
        onStatusChange?("GPS: 定位中...", false)
    }

    func stopUpdates() {
        guard isUpdating else { return }
        isUpdating = false
        locationManager.stopUpdatingLocation()
    }

    func resetSlidingWindow() {
        gpsBuffer.removeAll()
        smoothedSpeedKmh = 0
    }

    private func enableBackgroundLocationIfSupported() {
        if let modes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String],
           modes.contains("location") {
            locationManager.allowsBackgroundLocationUpdates = true
            locationManager.showsBackgroundLocationIndicator = true
        }
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse:
            startUpdates()
            manager.requestAlwaysAuthorization()
        case .authorizedAlways:
            startUpdates()
        case .denied, .restricted:
            onStatusChange?("GPS: 未授權", false)
        case .notDetermined:
            onStatusChange?("GPS: 等待定位", false)
        @unknown default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        for loc in locations {
            let acc = loc.horizontalAccuracy
            // Filter invalid or noisy GPS fixes (> 35m)
            if acc < 0 || acc > 35 { continue }

            let lat = loc.coordinate.latitude
            let lon = loc.coordinate.longitude
            let nowSec = loc.timestamp.timeIntervalSince1970

            onStatusChange?("GPS: ±\(Int(acc.rounded()))m", true)

            gpsBuffer.append(BufferedPoint(timestampSec: nowSec, lat: lat, lon: lon))

            // 4.5-second sliding window
            while gpsBuffer.count > 2 && (nowSec - gpsBuffer[0].timestampSec) > 4.5 {
                gpsBuffer.removeFirst()
            }

            guard gpsBuffer.count >= 2 else { continue }

            let prev = gpsBuffer[gpsBuffer.count - 2]
            let stepM = FormatUtils.haversineM(
                lat1: prev.lat, lon1: prev.lon,
                lat2: lat, lon2: lon
            )

            let oldest = gpsBuffer[0]
            let winDt = nowSec - oldest.timestampSec
            let winDist = FormatUtils.haversineM(
                lat1: oldest.lat, lon1: oldest.lon,
                lat2: lat, lon2: lon
            )

            var rawKmh = winDt >= 1.5 ? (winDist / winDt) * 3.6 : 0.0
            if rawKmh < 0.7 || rawKmh > 35.0 {
                rawKmh = 0.0
            }

            smoothedSpeedKmh = 0.65 * smoothedSpeedKmh + 0.35 * rawKmh

            let update = GPSUpdate(
                latitude: lat,
                longitude: lon,
                accuracy: acc,
                stepM: stepM,
                smoothedSpeedKmh: smoothedSpeedKmh,
                timestamp: loc.timestamp
            )
            onUpdate?(update)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        onStatusChange?("GPS: 訊號弱", false)
    }
}
