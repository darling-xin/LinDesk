import SwiftUI

/// 首页概览卡片：显示日期、今日排班、明日班次、昆明实时天气及温差穿衣建议（极简低噪配色）
struct WeatherOverviewCard: View {
    let date: Date
    let todayShift: ShiftTemplate?
    let tomorrowShift: ShiftTemplate?
    let weather: KunmingWeatherSnapshot
    let isRefreshingWeather: Bool
    let onRefreshWeather: () -> Void

    private var dateTitle: String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_Hans_CN")
        df.dateFormat = "M月d日 EEEE"
        return df.string(from: date)
    }

    var body: some View {
        LinCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(dateTitle)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(AppTheme.textPrimary)
                        HStack(spacing: 6) {
                            Text("明日：\(tomorrowShift?.name ?? "未排班")")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(AppTheme.textMuted)
                            if let tomorrowShift, !tomorrowShift.isRestLike {
                                Text(tomorrowShift.startTimeText)
                                    .font(.system(size: 12, weight: .semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                    }

                    Spacer()

                    if let todayShift {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color(hex: todayShift.colorHex))
                                .frame(width: 7, height: 7)
                            Text("今日 \(todayShift.name)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(AppTheme.raised, in: Capsule())
                    }
                }

                Divider().overlay(AppTheme.hairline)

                HStack(alignment: .center, spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(AppTheme.raised)
                            .frame(width: 52, height: 52)
                        Image(systemName: weather.symbolName)
                            .font(.system(size: 24))
                            .foregroundStyle(AppTheme.accent)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(weather.temperature)°")
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("\(weather.city) · \(weather.conditionText)")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        Text("最高 \(weather.highTemp)° / 最低 \(weather.lowTemp)° · 湿度 \(weather.humidity)% · UV \(weather.uvIndex)")
                            .font(.system(size: 12, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.textMuted)
                    }

                    Spacer()

                    Button(action: onRefreshWeather) {
                        Image(systemName: isRefreshingWeather ? "arrow.trianglehead.2.clockwise" : "arrow.clockwise")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                            .frame(width: 30, height: 30)
                            .background(AppTheme.raised, in: Circle())
                    }
                    .buttonStyle(.plain)
                }

                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "tshirt.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppTheme.accent)
                        .padding(.top, 2)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("穿衣建议 · \(weather.dressingTitle)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(weather.dressingDetail)
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: AppTheme.innerCardRadius, style: .continuous))
            }
        }
    }
}
