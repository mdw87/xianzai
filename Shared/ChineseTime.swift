//
//  ChineseTime.swift
//  XianZai
//
//  Converts a time of day into Chinese characters and pinyin.
//

import Foundation

struct ChineseTime {
    let characters: String
    let pinyin: String

    init(date: Date = .now, calendar: Calendar = .current) {
        let comps = calendar.dateComponents([.hour, .minute], from: date)
        self.init(hour: comps.hour ?? 0, minute: comps.minute ?? 0)
    }

    init(hour: Int, minute: Int) {
        let period = Self.period(forHour: hour)
        let h = hour % 12 == 0 ? 12 : hour % 12
        // 两点 (liǎng diǎn) is used for 2 o'clock rather than 二点.
        let hourWord = h == 2 ? (chars: "两", pinyin: "liǎng") : Self.number(h)

        var chars = period.chars + hourWord.chars + "点"
        var pin = period.pinyin + " " + hourWord.pinyin + " diǎn"

        switch minute {
        case 0:
            break
        case 15:
            chars += "一刻"
            pin += " yí kè"
        case 30:
            chars += "半"
            pin += " bàn"
        case 45:
            chars += "三刻"
            pin += " sān kè"
        case 1...9:
            // Single-digit minutes take a leading 零 (líng).
            let m = Self.number(minute)
            chars += "零" + m.chars + "分"
            pin += " líng " + m.pinyin + " fēn"
        default:
            let m = Self.number(minute)
            chars += m.chars + "分"
            pin += " " + m.pinyin + " fēn"
        }

        characters = chars
        pinyin = pin
    }

    /// Full sentence form: 现在… ("It is now…")
    var sentenceCharacters: String { "现在" + characters }
    var sentencePinyin: String { "xiànzài " + pinyin }

    private static let digitChars = ["零", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
    private static let digitPinyin = ["líng", "yī", "èr", "sān", "sì", "wǔ", "liù", "qī", "bā", "jiǔ", "shí"]

    private static func number(_ n: Int) -> (chars: String, pinyin: String) {
        switch n {
        case 0...10:
            return (digitChars[n], digitPinyin[n])
        case 11...19:
            return ("十" + digitChars[n - 10], "shí " + digitPinyin[n - 10])
        default:
            let tens = n / 10
            let ones = n % 10
            var chars = digitChars[tens] + "十"
            var pin = digitPinyin[tens] + " shí"
            if ones > 0 {
                chars += digitChars[ones]
                pin += " " + digitPinyin[ones]
            }
            return (chars, pin)
        }
    }

    private static func period(forHour hour: Int) -> (chars: String, pinyin: String) {
        switch hour {
        case 0...4: return ("凌晨", "língchén")   // late night / before dawn
        case 5...8: return ("早上", "zǎoshang")   // morning
        case 9...11: return ("上午", "shàngwǔ")   // late morning
        case 12: return ("中午", "zhōngwǔ")       // noon
        case 13...17: return ("下午", "xiàwǔ")    // afternoon
        default: return ("晚上", "wǎnshang")      // evening
        }
    }
}
