import Foundation
import Observation

public struct KunmingWeatherSnapshot: Equatable, Sendable {
    public var city: String
    public var temperature: Int
    public var apparentTemp: Int
    public var highTemp: Int
    public var lowTemp: Int
    public var humidity: Int
    public var uvIndex: Int
    public var rainProbability: Int
    public var conditionText: String
    public var symbolName: String
    public var dressingTitle: String
    public var dressingDetail: String
    public var updatedAt: Date
    public var isLiveFromNetwork: Bool

    public static let fallback = KunmingWeatherSnapshot(
        city: "昆明",
        temperature: 17,
        apparentTemp: 16,
        highTemp: 20,
        lowTemp: 8,
        humidity: 52,
        uvIndex: 7,
        rainProbability: 10,
        conditionText: "晴间多云",
        symbolName: "cloud.sun.fill",
        dressingTitle: "薄针织 + 轻便防风外套",
        dressingDetail: "春城早晚温差约 12°C，通勤地铁空调温润，建议洋葱式叠穿并做好防晒。",
        updatedAt: Date(),
        isLiveFromNetwork: false
    )
}

@MainActor
@Observable
public final class WeatherService {
    public private(set) var snapshot: KunmingWeatherSnapshot = .fallback
    public private(set) var isRefreshing = false

    public init() {}

    public func refreshKunmingWeather() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        // 昆明市中心/呈贡区兼容坐标，使用免费免 Key 的 Open-Meteo 实时天气接口
        let urlString = "https://api.open-meteo.com/v1/forecast?latitude=24.8801&longitude=102.8329&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,uv_index&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max,uv_index_max&timezone=Asia%2FShanghai&forecast_days=1"
        guard let url = URL(string: urlString) else { return }

        var request = URLRequest(url: url)
        request.timeoutInterval = 8

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            let decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
            let temp = Int(round(decoded.current.temperature2m))
            let apparent = Int(round(decoded.current.apparentTemperature))
            let high = Int(round(decoded.daily.temperature2mMax.first ?? Double(temp + 4)))
            let low = Int(round(decoded.daily.temperature2mMin.first ?? Double(temp - 6)))
            let humidity = Int(round(decoded.current.relativeHumidity2m))
            let uv = Int(round(decoded.current.uvIndex ?? decoded.daily.uvIndexMax.first ?? 6))
            let rainProb = Int(round(decoded.daily.precipitationProbabilityMax.first ?? 10))
            let code = decoded.current.weatherCode

            let (cond, symbol) = mapWeatherCode(code)
            let (dressTitle, dressDetail) = makeKunmingDressingAdvice(
                temp: temp,
                high: high,
                low: low,
                uv: uv,
                rainProb: rainProb,
                weatherCode: code
            )

            snapshot = KunmingWeatherSnapshot(
                city: "昆明",
                temperature: temp,
                apparentTemp: apparent,
                highTemp: high,
                lowTemp: low,
                humidity: humidity,
                uvIndex: uv,
                rainProbability: rainProb,
                conditionText: cond,
                symbolName: symbol,
                dressingTitle: dressTitle,
                dressingDetail: dressDetail,
                updatedAt: Date(),
                isLiveFromNetwork: true
            )
        } catch {
            // 网络不可用时保留当前已有天气或温和兜底数据，绝不打断使用
        }
    }

    private func mapWeatherCode(_ code: Int) -> (String, String) {
        switch code {
        case 0: return ("晴朗", "sun.max.fill")
        case 1, 2: return ("晴间多云", "cloud.sun.fill")
        case 3: return ("多云", "cloud.fill")
        case 45, 48: return ("轻雾", "cloud.fog.fill")
        case 51, 53, 55, 61, 63, 65, 80, 81, 82: return ("小雨阵雨", "cloud.rain.fill")
        case 95, 96, 99: return ("雷阵雨", "cloud.bolt.rain.fill")
        default: return ("多云间晴", "cloud.sun.fill")
        }
    }

    private func makeKunmingDressingAdvice(
        temp: Int,
        high: Int,
        low: Int,
        uv: Int,
        rainProb: Int,
        weatherCode: Int
    ) -> (String, String) {
        let range = high - low
        var parts: [String] = []

        let headline: String
        if temp >= 24 {
            headline = "透气短袖 + 轻薄防晒开衫"
            parts.append("白天暖和，穿浅色透气单品很舒服")
        } else if temp >= 18 {
            headline = "长袖衬衫 / 薄针织 + 轻外套"
            parts.append("体感舒适温和，早晚加一件小开衫刚刚好")
        } else if temp >= 12 {
            headline = "打底针织 + 风衣 / 针织开衫"
            parts.append("清晨通勤略凉，白日阳光下会明显转暖")
        } else {
            headline = "保暖内搭 + 夹克 / 轻羽绒"
            parts.append("今天气温偏低，注意颈肩保暖")
        }

        if range >= 10 {
            parts.append("昆明昼夜温差达 \(range)°C，早晚务必添衣")
        }
        if rainProb >= 40 || (weatherCode >= 51 && weatherCode <= 82) {
            parts.append("降雨概率 \(rainProb)%，包里记得装晴雨伞")
        } else if uv >= 6 {
            parts.append("高原紫外线较强 (UV \(uv))，记得涂防晒")
        }

        return (headline, parts.joined(separator: "；") + "。")
    }
}

private struct OpenMeteoResponse: Decodable {
    struct Current: Decodable {
        let temperature2m: Double
        let relativeHumidity2m: Double
        let apparentTemperature: Double
        let weatherCode: Int
        let uvIndex: Double?

        enum CodingKeys: String, CodingKey {
            case temperature2m = "temperature_2m"
            case relativeHumidity2m = "relative_humidity_2m"
            case apparentTemperature = "apparent_temperature"
            case weatherCode = "weather_code"
            case uvIndex = "uv_index"
        }
    }

    struct Daily: Decodable {
        let temperature2mMax: [Double]
        let temperature2mMin: [Double]
        let precipitationProbabilityMax: [Double]
        let uvIndexMax: [Double]

        enum CodingKeys: String, CodingKey {
            case temperature2mMax = "temperature_2m_max"
            case temperature2mMin = "temperature_2m_min"
            case precipitationProbabilityMax = "precipitation_probability_max"
            case uvIndexMax = "uv_index_max"
        }
    }

    let current: Current
    let daily: Daily
}
