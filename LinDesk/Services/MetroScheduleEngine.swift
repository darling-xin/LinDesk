import Foundation

public enum MetroScheduleEngine {
    /// 根据当前时间、通勤设置及今日班次，计算昆明地铁播报信息及是否处于「上班前半小时置顶」窗口
    public static func evaluate(
        config: CommuteRouteConfig,
        todayShift: ShiftTemplate?,
        now: Date = Date()
    ) -> TrainBroadcastState {
        let cal = Calendar.current
        let hour = cal.component(.hour, from: now)
        let minute = cal.component(.minute, from: now)
        let second = cal.component(.second, from: now)
        let currentMinuteOfDay = hour * 60 + minute

        // 判断通勤窗口
        var isGoingHome = false
        var shouldPinToTop = false
        var shouldHighlightCard = false
        var phase: TrainBroadcastState.CommutePhase = .standby

        if let shift = todayShift, !shift.isRestLike,
           let shiftStart = shift.startDate(on: now, calendar: cal),
           let shiftEnd = shift.endDate(on: now, calendar: cal) {
            let minsToWork = shiftStart.timeIntervalSince(now) / 60.0
            let minsToOffWork = shiftEnd.timeIntervalSince(now) / 60.0

            // 上班前半小时（到上班后 5 分钟内）—— 置顶显示！
            if minsToWork <= 30 && minsToWork >= -5 {
                shouldPinToTop = true
                shouldHighlightCard = true
                isGoingHome = false
                phase = .goingToWork
            }
            // 下班前半小时（到下班后 25 分钟内）—— 显示返程方向但不置顶！
            else if minsToOffWork <= 30 && minsToOffWork >= -25 {
                shouldPinToTop = false
                shouldHighlightCard = config.showOffWorkMetro
                isGoingHome = true
                phase = .goingHome
            } else if now > shiftStart && now < shiftEnd {
                // 白天在岗时默认预展示下班返程或切换查看
                isGoingHome = true
                phase = .standby
            } else {
                isGoingHome = false
                phase = .standby
            }
        }

        let line = KunmingMetroData.line(for: config.lineId)
        let origin = isGoingHome ? config.workStation : config.homeStation
        let destination = isGoingHome ? config.homeStation : config.workStation

        let (routeStations, directionTerminal) = resolveStations(
            on: line,
            from: origin,
            to: destination
        )
        let stopCount = max(0, routeStations.count - 1)
        let rideMinutes = computeRideMinutes(on: line, routeStations: routeStations)

        let headway = headwayMinutes(for: line.id, minuteOfDay: currentMinuteOfDay, isWeekend: cal.isDateInWeekend(now))
        let isOperating = currentMinuteOfDay >= line.firstTrainMinuteOfDay && currentMinuteOfDay <= line.lastTrainMinuteOfDay

        var minutesUntilNext = 0
        var followingMinutes = headway
        var nextTrainTimeText = "--:--"
        var followingTrainTimeText = "--:--"
        var progress = 0.25

        if isOperating {
            // 使用首班车起算的周期发车模型 + 站点位移 + 用户校准偏移
            let stationOffset = (line.stations.firstIndex(of: origin) ?? 0) % headway
            let rawCycle = (currentMinuteOfDay - line.firstTrainMinuteOfDay - stationOffset - config.calibrationOffsetMinutes)
            let mod = ((rawCycle % headway) + headway) % headway
            let remain = mod == 0 ? headway : (headway - mod)
            minutesUntilNext = remain
            followingMinutes = remain + headway

            let exactNextDate = cal.date(byAdding: .minute, value: remain, to: now) ?? now
            let exactFollowDate = cal.date(byAdding: .minute, value: followingMinutes, to: now) ?? now
            nextTrainTimeText = formatHM(exactNextDate)
            followingTrainTimeText = formatHM(exactFollowDate)

            let elapsedFraction = (Double(headway - remain) + Double(second) / 60.0) / Double(headway)
            progress = min(0.96, max(0.08, elapsedFraction))
        }

        var tipText: String?
        if line.id == "line1", isGoingHome, destination == "驼峰街" {
            tipText = line.branchNote
        } else if line.id == "line1", !isGoingHome, origin == "驼峰街" {
            tipText = "步行约 \(config.walkToStationMinutes) 分钟至驼峰街站 · 直达无需换乘"
        } else {
            tipText = "步行约 \(config.walkToStationMinutes) 分钟进站 · 全程约 \(rideMinutes) 分钟"
        }

        return TrainBroadcastState(
            line: line,
            originStation: origin,
            destinationStation: destination,
            directionTerminal: directionTerminal,
            routeStations: routeStations,
            stopCount: stopCount,
            rideMinutes: rideMinutes,
            minutesUntilNextTrain: minutesUntilNext,
            nextTrainTimeText: nextTrainTimeText,
            followingTrainMinutes: followingMinutes,
            followingTrainTimeText: followingTrainTimeText,
            headwayMinutes: headway,
            trainApproachProgress: progress,
            isOperating: isOperating,
            phase: phase,
            shouldPinToTop: shouldPinToTop,
            shouldHighlightCard: shouldHighlightCard,
            tipText: tipText
        )
    }

    public static func resolveStations(on line: MetroLine, from origin: String, to destination: String) -> ([String], String) {
        guard let i = line.stations.firstIndex(of: origin),
              let j = line.stations.firstIndex(of: destination) else {
            return ([origin, destination], line.backwardTerminal)
        }
        if i <= j {
            return (Array(line.stations[i...j]), line.forwardTerminal)
        } else {
            return (Array(line.stations[j...i].reversed()), line.backwardTerminal)
        }
    }

    public static func computeRideMinutes(on line: MetroLine, routeStations: [String]) -> Int {
        guard routeStations.count > 1 else { return 0 }
        var total = 0
        for idx in 0..<(routeStations.count - 1) {
            total += line.segmentMinutes(from: routeStations[idx], to: routeStations[idx + 1])
        }
        return total
    }

    public static func headwayMinutes(for lineId: String, minuteOfDay: Int, isWeekend: Bool) -> Int {
        if lineId == "line6" { return 12 }
        if isWeekend {
            return (minuteOfDay >= 9 * 60 && minuteOfDay <= 20 * 60) ? 7 : 9
        }
        // 工作日早高峰 07:30-09:00、晚高峰 17:15-19:15 约 5-6 分钟一班；平峰 8 分钟；深夜 10 分钟
        if (minuteOfDay >= 7 * 60 + 30 && minuteOfDay <= 9 * 60) ||
           (minuteOfDay >= 17 * 60 + 15 && minuteOfDay <= 19 * 60 + 15) {
            return 6
        }
        if minuteOfDay >= 21 * 60 + 30 {
            return 10
        }
        return 8
    }

    private static func formatHM(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df.string(from: date)
    }
}
