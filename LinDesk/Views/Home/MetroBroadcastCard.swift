import SwiftUI

/// 昆明地铁播报卡片：保持极简干净底面，仅在线路徽章与横线播报轨道上使用地铁线路色
struct MetroBroadcastCard: View {
    let broadcast: TrainBroadcastState
    let onTapSettings: () -> Void

    private var lineColor: Color {
        Color(hex: broadcast.line.colorHex)
    }

    var body: some View {
        LinCard(tintColor: broadcast.shouldPinToTop ? AppTheme.accent : nil) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 8) {
                    Text("昆明地铁 · \(broadcast.line.shortName)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(lineColor, in: Capsule())

                    Text("往 \(broadcast.directionTerminal)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppTheme.textSecondary)

                    Spacer()

                    if broadcast.shouldPinToTop {
                        Label("上班前半小时 · 已置顶", systemImage: "pin.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(AppTheme.accent)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(AppTheme.raised, in: Capsule())
                    } else if broadcast.phase == .goingHome {
                        Text("下班返程")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(AppTheme.raised, in: Capsule())
                    }

                    Button(action: onTapSettings) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                            .frame(width: 28, height: 28)
                            .background(AppTheme.raised, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("更改地铁站点与线路")
                }

                HStack(alignment: .lastTextBaseline, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(broadcast.originStation) 站进站")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(AppTheme.textSecondary)
                        Text(broadcast.statusHeadline)
                            .font(.system(size: 21, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(broadcast.minutesUntilNextTrain <= 2 ? AppTheme.danger : AppTheme.textPrimary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 3) {
                        Text("发车 \(broadcast.nextTrainTimeText)")
                            .font(.system(size: 14, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.accent)
                        Text("下一班 \(broadcast.followingTrainTimeText) · 约每\(broadcast.headwayMinutes)分")
                            .font(.system(size: 12, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.textMuted)
                    }
                }

                MetroTrackLineView(
                    stations: broadcast.routeStations,
                    lineColor: lineColor,
                    trainProgress: broadcast.trainApproachProgress
                )

                HStack(spacing: 8) {
                    Image(systemName: "tram.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(lineColor)

                    Text("\(broadcast.originStation) → \(broadcast.destinationStation) · 共 \(broadcast.stopCount) 站 · 约 \(broadcast.rideMinutes) 分钟")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppTheme.textPrimary)

                    Spacer()
                }

                if let tip = broadcast.tipText {
                    Text(tip)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
    }
}

private struct MetroTrackLineView: View {
    let stations: [String]
    let lineColor: Color
    let trainProgress: Double

    private var displayedStations: [String] {
        guard stations.count > 6 else { return stations }
        var picked: [String] = [stations.first!]
        let step = Double(stations.count - 1) / 4.0
        for k in 1...3 {
            picked.append(stations[Int(round(Double(k) * step))])
        }
        picked.append(stations.last!)
        return picked
    }

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let width = max(40, geo.size.width)
                let pad: CGFloat = 14
                let usable = width - pad * 2
                let count = max(2, displayedStations.count)

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(lineColor.opacity(0.20))
                        .frame(width: usable, height: 5)
                        .offset(x: pad)

                    Capsule()
                        .fill(lineColor)
                        .frame(width: max(12, usable * trainProgress), height: 5)
                        .offset(x: pad)

                    ForEach(0..<count, id: \.self) { idx in
                        let ratio = Double(idx) / Double(count - 1)
                        let xPos = pad + usable * ratio
                        let isEndpoint = (idx == 0 || idx == count - 1)

                        Circle()
                            .fill(isEndpoint ? lineColor : AppTheme.card)
                            .frame(width: isEndpoint ? 12 : 9, height: isEndpoint ? 12 : 9)
                            .overlay {
                                Circle().strokeBorder(lineColor, lineWidth: isEndpoint ? 2.5 : 2)
                            }
                            .position(x: xPos, y: 12)
                    }

                    HStack(spacing: 3) {
                        Image(systemName: "arrowtriangle.right.fill")
                            .font(.system(size: 8))
                            .foregroundStyle(.white)
                    }
                    .frame(width: 22, height: 14)
                    .background(lineColor, in: Capsule())
                    .position(x: pad + usable * min(0.88, max(0.06, trainProgress * 0.25)), y: 12)
                }
            }
            .frame(height: 24)

            HStack(alignment: .top, spacing: 2) {
                ForEach(Array(displayedStations.enumerated()), id: \.offset) { idx, name in
                    let isEndpoint = (idx == 0 || idx == displayedStations.count - 1)
                    Text(name.replacingOccurrences(of: "站", with: ""))
                        .font(.system(size: isEndpoint ? 11 : 10, weight: isEndpoint ? .bold : .medium))
                        .foregroundStyle(isEndpoint ? AppTheme.textPrimary : AppTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity, alignment: idx == 0 ? .leading : (idx == displayedStations.count - 1 ? .trailing : .center))
                }
            }
        }
    }
}
