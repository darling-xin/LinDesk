# Lin desk — 给她的简约手帐风私人 iPhone 桌面工作台

「**Lin desk**」是一款专为 iPhone 打造、遵循苹果 **iOS 26 Liquid Glass（液态玻璃）** 设计规范的私人日常与护考助手。视觉走干净克制的 **极简单一主题色路线（支持 6 套主题配色与浅/深色切换）**，搭配定制手帐工作台风格图标、昆明实时天气与穿衣建议、昆明地铁 1 号线播报（上班前半小时自动置顶）、**排班图片/表格智能导入（参照 Kyle Desk 二维坐标网格与 Vision 表格算法）**、护考冲刺、方形倒计时卡片与心愿清单，以及**上下班前 5 分钟锁屏超大鲜艳打卡卡片（ActivityKit + AlarmKit）**。

---

## 目录结构

```text
LinDesk/
├── LinDesk.xcodeproj/              # 可直接用 Mac Xcode 打开的工程文件
├── project.yml                     # XcodeGen 配置（可选）
├── Shared/                         # 主 App 与锁屏小组件共享模型与 AppGroupStore
│   ├── Models/
│   │   ├── ShiftModels.swift       # 排班模板、周一基准日历、班次正则/模糊匹配
│   │   ├── MetroModels.swift       # 昆明地铁 1~6 号线全站点、默认驼峰街↔星耀路
│   │   ├── StudyModels.swift       # 护考倒计时与每日任务模型
│   │   ├── JournalModels.swift     # 生日倒计时、心愿清单、首页模块顺序
│   │   └── PunchActivityAttributes.swift # 锁屏 Live Activity + 锁屏「我已打卡」Intent
│   └── Services/
│       └── AppGroupStore.swift     # 主 App 与 Widget 共享持久化存储
├── LinDesk/                        # 主应用代码
│   ├── App/                        # LinDeskApp 4-Tab 液态玻璃入口与 AppState
│   ├── DesignSystem/               # 6 套极简配色主题 (Theme.swift) & iOS 26 glassEffect 封装
│   ├── Services/
│   │   ├── ScheduleParserService.swift # 参照 Kyle Desk 的 Vision + 二维锚点排班识别算法
│   │   ├── WeatherService.swift    # Open-Meteo 昆明实时天气与温差穿衣建议
│   │   ├── MetroScheduleEngine.swift # 昆明地铁发车推算与上班前半小时自动置顶
│   │   └── PunchReminderManager.swift # AlarmKit + Live Activity + 时间敏感通知
│   ├── Views/
│   │   ├── Home/                   # 首页（常驻顶部倒休、地铁播报、发报表/录工作表、天气穿衣、打卡弹窗）
│   │   ├── NurseExam/              # 第二页：护考倒计时 + 每日学习任务
│   │   ├── Schedule/               # 第三页：今日/明日排班、图片/文本导入、删本周/删全部、改班次时间
│   │   └── Journal/                # 第四页：手帐分段（本月日历 + 方形倒计时卡 + 心愿清单）
│   └── Resources/                  # 1024x1024 定制图标 Assets.xcassets、Info.plist、Entitlements
├── LinDeskWidgets/                 # WidgetKit & ActivityKit 锁屏超大提醒与倒休小组件
└── preview/
    └── lin_desk_preview.html       # 浏览器直接打开体验的高保真交互预览版
```

---

## 核心特性升级说明

- **6 套简约主题配色 + 浅色/深色模式**：首页左上角调色板按钮可随时切换 `薄荷青瓷`、`蜜桃珊瑚`、`海盐晴空`、`樱花莓果`、`鼠尾草茶`、`暖杏奶油`，整体页面采用干净中性微染底色、实心细边卡片与单一主强调色，久看清爽不花哨；仅上下班前 5 分钟弹窗与锁屏大卡片保留高饱和警示色。
- **排班图片导入 & 删除（Kyle Desk 算法）**：
  - 第三页「排班表」右上角提供 **「导入排班」** 按钮（支持从相册选取排班截图 OCR 识别、剪贴板粘贴、Excel/微信表格粘贴），导入前可在二维人员×日期预览网格中逐格点选微调。
  - 识别逻辑参照 Kyle Desk：iOS 26+ 优先调用原生 `RecognizeDocumentsRequest` 表格结构提取，低版本或无边框截图自动降级为 `VNRecognizeTextRequest` 二维坐标视觉行聚类 + 列锚点对齐 + 空单元格保留 + 表头日期/跨年推算。
  - 右上角「更多」菜单支持一键 **「删除本周排班」** 与 **「删除全部排班数据」**（均带二次确认弹窗）。
- **方形描边倒计时卡片**：第四页「手帐 -> 日历倒计时」中，生日、纪念日与重要日倒计时采用双列 1:1 方形描边卡片网格呈现，清晰耐看。

---

## 云端打包与侧载安装（无需自备 Mac）

本仓库已配置 GitHub Actions 工作流（`.github/workflows/build-ios.yml`，运行环境 `macos-26` / Xcode 26），每次推送到 `main` 分支或手动触发都会自动编译并打包无签名 `.ipa` 安装包：

1. 打开仓库顶部 **Actions** -> 选择最新的 **Build iOS IPA** 运行记录。
2. 在页面底部 **Artifacts** 下载对应版本：
   - **`LinDesk-ipa`（推荐完整版）**：包含 `LinDeskWidgets.appex`（锁屏实时打卡大卡片、灵动岛与桌面倒休小组件）；使用免费 Apple ID 侧载时会占用 2 个 App ID 名额。
   - **`LinDesk-NoExtensions-ipa`（单 App ID 精简版）**：已移除小组件扩展，仅占用 1 个 App ID 名额，适合免费个人账号扩展名额已满时安装。
3. 解压下载的 `.zip` 得到 `.ipa` 文件，使用 **SideStore / AltStore / Sideloadly / 爱思助手 / 巨魔（TrollStore）** 签名安装到她的 iPhone；首次打开如提示「未受信任的开发者」，前往 **设置 -> 通用 -> VPN 与设备管理** 信任证书即可（侧载提示保留或移除扩展时，若需完整小组件与锁屏大卡片请选择保持/分配 App ID）。

---

## 在 Mac 上编译安装到她的 iPhone

1. 将整个 `LinDesk` 文件夹拷贝到 Mac（推荐 **Xcode 26+** 与 **iOS 18 ~ iOS 26** 真机或模拟器；工程已对 `RecognizeDocumentsRequest`、`glassEffect` 与 `AlarmKit` 做了 `#if compiler(>=6.2)` 与 `#available(iOS 26.0, *)` 条件守卫）。
2. 双击打开 `LinDesk.xcodeproj`。
3. 在左侧工程根节点 `LinDesk` -> **Signing & Capabilities** 中，为 **`LinDesk`** 与 **`LinDeskWidgets`** 两个 Target 选择你的 Apple ID 个人团队签名（无需付费开发者账号即可安装到她的 iPhone）。
4. 连接她的 iPhone 并开启开发者模式，点击 **Run (⌘R)** 编译安装即可。
