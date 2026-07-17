//
//  SunTimes.swift
//  XianZai
//
//  Local sunrise/sunset from the standard solar-position approximation,
//  plus the app-group storage the app and widget share for coordinates.
//

import Foundation

enum AppGroup {
    static let id = "group.co.bloomsoftware.XianZai"

    static func store(latitude: Double, longitude: Double) {
        let defaults = UserDefaults(suiteName: id)
        defaults?.set(latitude, forKey: "latitude")
        defaults?.set(longitude, forKey: "longitude")
    }

    static func storedCoordinate() -> (latitude: Double, longitude: Double)? {
        guard let defaults = UserDefaults(suiteName: id),
              defaults.object(forKey: "latitude") != nil,
              defaults.object(forKey: "longitude") != nil else { return nil }
        return (defaults.double(forKey: "latitude"), defaults.double(forKey: "longitude"))
    }
}

/// Sunrise and sunset as local hour fractions (e.g. 5.95 ≈ 5:57 AM).
/// Accurate to a few minutes, which is plenty for a scene backdrop.
struct SunTimes {
    let sunrise: Double
    let sunset: Double

    init(date: Date, latitude: Double, longitude: Double,
         timeZone: TimeZone = .current, calendar: Calendar = .current) {
        let n = Double(calendar.ordinality(of: .day, in: .year, for: date) ?? 1)
        let rad = Double.pi / 180

        // Solar declination, degrees.
        let declination = -23.44 * cos((360 / 365 * (n + 10)) * rad)

        // Hour angle at sunrise/sunset, including atmospheric refraction (-0.83°).
        // Clamping handles polar day/night.
        var cosH = (sin(-0.83 * rad) - sin(latitude * rad) * sin(declination * rad))
            / (cos(latitude * rad) * cos(declination * rad))
        cosH = min(max(cosH, -1), 1)
        let hourAngle = acos(cosH) / rad / 15

        // Equation of time, minutes.
        let b = (360 / 364 * (n - 81)) * rad
        let equationOfTime = 9.87 * sin(2 * b) - 7.53 * cos(b) - 1.5 * sin(b)

        let solarNoonUTC = 12 - longitude / 15 - equationOfTime / 60
        let utcOffset = Double(timeZone.secondsFromGMT(for: date)) / 3600

        func normalized(_ h: Double) -> Double {
            var x = h.truncatingRemainder(dividingBy: 24)
            if x < 0 { x += 24 }
            return x
        }
        sunrise = normalized(solarNoonUTC - hourAngle + utcOffset)
        sunset = normalized(solarNoonUTC + hourAngle + utcOffset)
    }
}
