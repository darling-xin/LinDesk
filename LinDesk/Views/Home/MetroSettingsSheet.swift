import SwiftUI

/// 昆明地铁换线/换站配置弹窗：后续换公司可随时更改昆明任意线路及上下车站点
struct MetroSettingsSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var selectedLineId: String = "line1"
    @State private var homeStation: String = "驼峰街"
    @State private var workStation: String = "星耀路"
    @State private var walkMinutes: Int = 5
    @State private var calibrationOffset: Int = 0
    @State private var showOffWorkMetro: Bool = true

    private var currentLine: MetroLine {
        KunmingMetroData.line(for: selectedLineId)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("选择昆明地铁线路") {
                    Picker("地铁线路", selection: $selectedLineId) {
                        ForEach(KunmingMetroData.lines) { line in
                            HStack {
                                Circle()
                                    .fill(Color(hex: line.colorHex))
                                    .frame(width: 10, height: 10)
                                Text(line.name)
                            }
                            .tag(line.id)
                        }
                    }
                    .onChange(of: selectedLineId) { _, newID in
                        let line = KunmingMetroData.line(for: newID)
                        if !line.stations.contains(homeStation) {
                            homeStation = line.stations.first ?? ""
                        }
                        if !line.stations.contains(workStation) {
                            workStation = line.stations.last ?? ""
                        }
                    }
                }

                Section("设置起点与公司站点") {
                    Picker("出发站（居住地）", selection: $homeStation) {
                        ForEach(currentLine.stations, id: \.self) { station in
                            Text(station).tag(station)
                        }
                    }

                    Picker("目的站（公司附近）", selection: $workStation) {
                        ForEach(currentLine.stations, id: \.self) { station in
                            Text(station).tag(station)
                        }
                    }

                    Button {
                        let tmp = homeStation
                        homeStation = workStation
                        workStation = tmp
                    } label: {
                        Label("对调出发站与目的站", systemImage: "arrow.up.arrow.down")
                    }
                }

                Section("进站与时刻校准") {
                    Stepper("步行到地铁口：\(walkMinutes) 分钟", value: $walkMinutes, in: 1...30)
                    Stepper("发车时刻微调：\(calibrationOffset >= 0 ? "+\(calibrationOffset)" : "\(calibrationOffset)") 分钟", value: $calibrationOffset, in: -6...6)
                    Toggle("下班前半小时也显示返程地铁（不置顶）", isOn: $showOffWorkMetro)
                }

                Section("路线预览") {
                    let route = MetroScheduleEngine.resolveStations(on: currentLine, from: homeStation, to: workStation)
                    let stops = max(0, route.0.count - 1)
                    let mins = MetroScheduleEngine.computeRideMinutes(on: currentLine, routeStations: route.0)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(homeStation) → \(workStation)")
                            .font(.headline)
                        Text("往「\(route.1)」方向 · 共 \(stops) 站 · 车程约 \(mins) 分钟")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("地铁通勤设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        appState.metroConfig = CommuteRouteConfig(
                            lineId: selectedLineId,
                            homeStation: homeStation,
                            workStation: workStation,
                            walkToStationMinutes: walkMinutes,
                            calibrationOffsetMinutes: calibrationOffset,
                            showOffWorkMetro: showOffWorkMetro
                        )
                        appState.persist()
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                let c = appState.metroConfig
                selectedLineId = c.lineId
                homeStation = c.homeStation
                workStation = c.workStation
                walkMinutes = c.walkToStationMinutes
                calibrationOffset = c.calibrationOffsetMinutes
                showOffWorkMetro = c.showOffWorkMetro
            }
        }
    }
}
