import Foundation

nonisolated enum L10nKey: CaseIterable, Sendable {
    // Tabs
    case tabQuick
    case tabAutoWalk
    case tabStats
    case tabSettings

    // Common Actions & Units
    case stepsUnit
    case minUnit
    case spmUnit
    case add
    case edit
    case done
    case reset
    case cancel
    case ok
    case notice
    case custom
    case successFallback
    case unknownError
    case switchToLightTheme
    case switchToDarkTheme

    // Quick Page
    case quickSubtitleAdd
    case quickSubtitleDeduct
    case todayBadge
    case addSteps
    case deduct
    case quickPresets
    case customAmount
    case noSavedPresets
    case restoreDefaults
    case defaultsRestored
    case editPreset
    case deletePreset
    case confirmAction
    case singleInjectionLimit
    case customAmountMaxHeader
    case saveLimit
    case newQuickPreset
    case editQuickPreset
    case presetStepCount
    case presetAmountPlaceholder
    case addPreset
    case saveChanges

    // Auto Walk Page
    case autoWalkTitle
    case autoWalkSubtitle
    case statusReady
    case statusWalking
    case statusPaused
    case presetsHeader
    case parametersHeader
    case duration
    case pace
    case humanizePace
    case humanizeSubtitle
    case keepScreenAwake
    case keepScreenAwakeSubtitle
    case walkOptions
    case walkOptionHumanizeShort
    case walkOptionAwakeShort
    case walkOptionsOff
    case estimatedTotal
    case startWalk
    case pause
    case resume
    case stop
    case stopAutoWalkTitle
    case keepWalking
    case stopWalk
    case walkStopped
    case endSessionPrompt
    case safeguardTriggered
    case approachingLimit
    case continueWalking
    case stopTimer
    case newPreset
    case editPresetTitle
    case presetTitleHeader
    case presetTitlePlaceholder
    case iconHeader
    case walkParametersHeader
    case failedInjectSteps
    case autoWalkCompleteTitle

    // Stats Page
    case statsTodayTitle
    case refreshTodaySteps
    case loadingHealthData
    case appleHealthTotal
    case dailyCeilingReached
    case dataSources
    case noStepDataToday
    case emptyStatsHint
    case appBadge
    case activityTimeline
    case chartHourly
    case chartLastHour
    case chartSevenDays
    case cumulativePace
    case estDistance
    case estEnergy
    case activeHours
    case dailyLimitLine
    case noActivityInRange
    case tapBarToInspect
    case allSources

    // Settings Page
    case settingsTitle
    case settingsSubtitle
    case appearanceAndLanguage
    case darkTheme
    case darkThemeActive
    case lightThemeActive
    case language
    case languageSubtitle
    case safetySafeguards
    case dailyMaximum
    case dailyMaximumSubtitle
    case dailyStepLimit
    case dailyStepLimitSubtitle
    case customDailyMaxHeader
    case saveDailyLimit
    case approachWarning
    case approachWarningSubtitle
    case warningThreshold
    case singleLimitSubtitle
    case customSingleCapHeader
    case saveInjectionLimit
    case lockScreenAndIsland
    case liveActivity
    case liveActivitySubtitle
    case refreshInterval
    case about
    case appLabel
    case versionLabel
    case privacyPolicy
    case privacyPolicySubtitle
    case privacyBadgeTitle
    case privacyBadgeSubtitle
    case privacySectionOnDeviceTitle
    case privacySectionOnDeviceBody
    case privacySectionHealthKitTitle
    case privacySectionHealthKitBody
    case privacySectionControlsTitle
    case privacySectionControlsBody
    case privacySectionNoTrackingTitle
    case privacySectionNoTrackingBody

    // Validation & HealthKit
    case errorInvalidNumber
    case errorNonPositive
    case errorEmptyTitle
    case errorHealthKitDenied
    case errorHealthKitSaveFailed

    // Home Screen Quick Actions
    case quickActionAddSubtitle
    case quickActionAutoWalkTitle
    case quickActionAutoWalkSubtitle

    // Custom Date & Time Step Injection
    case quickWhenNow
    case quickResetToNow
    case quickTargetDateTime
    case quickSpreadLabel
    case quickSpreadInstant
    case quickSpreadNaturalWalk
    case quickSpreadInstantCaption
    case quickSpreadNaturalWalkCaption
    case quickAutoResetToNow
    case errorFutureDate

    // Data Management / Erase GaitFit Steps
    case dataManagement
    case eraseAppStepsTitle
    case eraseAppStepsSubtitle
    case eraseButtonShort
    case eraseQuickPresets
    case erasePresetToday
    case erasePresetYesterday
    case erasePresetLast7Days
    case erasePresetLast30Days
    case eraseModeSingleDay
    case eraseModePeriod
    case eraseSelectDay
    case eraseFromLabel
    case eraseToLabel
    case eraseIncludeTime
    case eraseScanningEntries
    case eraseNoEntriesFound
    case eraseScopeDisclaimer
    case eraseConfirmTitle
    case eraseConfirmAction
    case eraseInvalidRange
}

nonisolated enum L10n {
    // swiftlint:disable:next function_body_length
    static func string(
        _ key: L10nKey,
        language: AppLanguage? = nil,
        defaults: UserDefaults = .standard
    ) -> String {
        let lang = language ?? AppLanguage.current(from: defaults)
        let entry = translations(for: key)
        switch lang {
        case .english: return entry.en
        case .traditionalChinese: return entry.zhHant
        case .japanese: return entry.ja
        case .korean: return entry.ko
        }
    }

    // MARK: - Parameterized Strings

    static func stepsCount(_ count: Int, language: AppLanguage) -> String {
        let n = count.formatted(.number)
        switch language {
        case .english: return "\(n) steps"
        case .traditionalChinese: return "\(n) 步"
        case .japanese: return "\(n) 歩"
        case .korean: return "\(n) 걸음"
        }
    }

    static func plusSteps(_ count: Int, language: AppLanguage) -> String {
        let n = count.formatted(.number)
        switch language {
        case .english: return "+\(n) steps"
        case .traditionalChinese: return "+\(n) 步"
        case .japanese: return "+\(n) 歩"
        case .korean: return "+\(n) 걸음"
        }
    }

    static func quickActionAddStepsTitle(_ amount: Int, language: AppLanguage) -> String {
        let n = amount.formatted(.number)
        switch language {
        case .english: return "Add \(n) Steps"
        case .traditionalChinese: return "新增 \(n) 步"
        case .japanese: return "\(n) 歩を追加"
        case .korean: return "\(n) 걸음 추가"
        }
    }

    static func eraseEntriesSummary(_ count: Int, appName: String, language: AppLanguage) -> String {
        let n = count.formatted(.number)
        switch language {
        case .english:
            return count == 1 ? "1 \(appName) entry" : "\(n) \(appName) entries"
        case .traditionalChinese:
            return "\(n) 筆 \(appName) 紀錄"
        case .japanese:
            return "\(appName) の記録 \(n) 件"
        case .korean:
            return "\(appName) 기록 \(n)건"
        }
    }

    static func eraseStepsCTA(_ steps: Int, language: AppLanguage) -> String {
        let n = steps.formatted(.number)
        switch language {
        case .english: return "Erase \(n) Steps"
        case .traditionalChinese: return "清除 \(n) 步"
        case .japanese: return "\(n) 歩を消去"
        case .korean: return "\(n) 걸음 지우기"
        }
    }

    static func eraseConfirmMessage(
        steps: Int,
        entryCount: Int,
        appName: String,
        language: AppLanguage
    ) -> String {
        let s = steps.formatted(.number)
        let e = entryCount.formatted(.number)
        switch language {
        case .english:
            let entryWord = entryCount == 1 ? "entry" : "entries"
            return
                "Permanently delete \(s) steps (\(e) \(appName) \(entryWord)) in the selected period? Steps from iPhone or Apple Watch will not be affected."
        case .traditionalChinese:
            return "確定要永久刪除所選期間內的 \(s) 步（共 \(e) 筆 \(appName) 紀錄）嗎？iPhone 與 Apple Watch 的步數不會受到影響。"
        case .japanese:
            return "選択した期間の \(s) 歩（\(appName) の記録 \(e) 件）を完全に削除しますか？iPhone や Apple Watch の歩数には影響しません。"
        case .korean:
            return "선택한 기간의 \(s) 걸음(\(appName) 기록 \(e)건)을 영구 삭제할까요? iPhone 및 Apple Watch 걸음 수는 영향을 받지 않습니다."
        }
    }

    static func erasedStepsToast(
        steps: Int,
        entryCount: Int,
        language: AppLanguage? = nil,
        defaults: UserDefaults = .standard
    ) -> String {
        let lang = language ?? AppLanguage.current(from: defaults)
        let s = steps.formatted(.number)
        let e = entryCount.formatted(.number)
        switch lang {
        case .english:
            let entryWord = entryCount == 1 ? "entry" : "entries"
            return "Erased \(s) steps (\(e) \(entryWord))"
        case .traditionalChinese:
            return "已清除 \(s) 步（共 \(e) 筆紀錄）"
        case .japanese:
            return "\(s) 歩（\(e) 件）を消去しました"
        case .korean:
            return "\(s) 걸음(\(e)건)을 지웠습니다"
        }
    }

    static func noAppEntriesInRange(
        appName: String,
        language: AppLanguage? = nil,
        defaults: UserDefaults = .standard
    ) -> String {
        let lang = language ?? AppLanguage.current(from: defaults)
        switch lang {
        case .english:
            return "No \(appName) step entries found in the selected period."
        case .traditionalChinese:
            return "在所選期間內找不到 \(appName) 建立的步數紀錄。"
        case .japanese:
            return "選択した期間に \(appName) の歩数記録は見つかりませんでした。"
        case .korean:
            return "선택한 기간에 \(appName) 걸음 기록이 없습니다."
        }
    }

    static func targetSteps(_ count: Int, language: AppLanguage) -> String {
        let n = count.formatted(.number)
        switch language {
        case .english: return "\(n) target steps"
        case .traditionalChinese: return "目標 \(n) 步"
        case .japanese: return "目標 \(n) 歩"
        case .korean: return "목표 \(n) 걸음"
        }
    }

    static func maxCap(_ count: Int, language: AppLanguage) -> String {
        let n = count.formatted(.number)
        switch language {
        case .english: return "Max \(n)"
        case .traditionalChinese: return "上限 \(n)"
        case .japanese: return "上限 \(n)"
        case .korean: return "최대 \(n)"
        }
    }

    static func upTo(_ count: Int, language: AppLanguage) -> String {
        let n = count.formatted(.number)
        switch language {
        case .english: return "Up to \(n)"
        case .traditionalChinese: return "最高 \(n)"
        case .japanese: return "最大 \(n)"
        case .korean: return "최대 \(n)"
        }
    }

    static func validRangeSteps(lower: Int, upper: Int, clamped: Bool, language: AppLanguage) -> String {
        let lo = lower.formatted(.number)
        let hi = upper.formatted(.number)
        if clamped {
            switch language {
            case .english: return "Valid range: \(lo) – \(hi) steps (values outside are clamped)."
            case .traditionalChinese: return "有效範圍：\(lo) – \(hi) 步（超出範圍將自動調整）。"
            case .japanese: return "有効範囲：\(lo) ～ \(hi) 歩（範囲外の値は自動調整されます）。"
            case .korean: return "유효 범위: \(lo) – \(hi) 걸음 (범위를 벗어나면 자동 조정됩니다)."
            }
        }
        switch language {
        case .english: return "Valid range: \(lo) – \(hi) steps."
        case .traditionalChinese: return "有效範圍：\(lo) – \(hi) 步。"
        case .japanese: return "有効範囲：\(lo) ～ \(hi) 歩。"
        case .korean: return "유효 범위: \(lo) – \(hi) 걸음."
        }
    }

    static func confirmActionMessage(isAdding: Bool, steps: Int, language: AppLanguage) -> String {
        let n = steps.formatted(.number)
        if isAdding {
            switch language {
            case .english: return "Are you sure you want to add \(n) steps?"
            case .traditionalChinese: return "確定要新增 \(n) 步嗎？"
            case .japanese: return "\(n) 歩を追加してもよろしいですか？"
            case .korean: return "\(n) 걸음을 추가하시겠습니까?"
            }
        }
        switch language {
        case .english: return "Are you sure you want to deduct \(n) steps?"
        case .traditionalChinese: return "確定要扣除 \(n) 步嗎？"
        case .japanese: return "\(n) 歩を差し引いてもよろしいですか？"
        case .korean: return "\(n) 걸음을 차감하시겠습니까?"
        }
    }

    static func confirmAddAtDateMessage(steps: Int, date: Date, language: AppLanguage) -> String {
        let n = steps.formatted(.number)
        let formattedDate = date.formatted(
            Date.FormatStyle(date: .abbreviated, time: .shortened).locale(language.locale)
        )
        switch language {
        case .english: return "Add \(n) steps to Apple Health on \(formattedDate)?"
        case .traditionalChinese: return "確定要在 \(formattedDate) 新增 \(n) 步至 Apple 健康嗎？"
        case .japanese: return "\(formattedDate) に \(n) 歩を Apple ヘルスケアへ追加しますか？"
        case .korean: return "\(formattedDate)에 \(n) 걸음을 Apple 건강에 추가하시겠습니까?"
        }
    }

    static func stepsAddedAtDate(
        _ steps: Int,
        date: Date,
        language: AppLanguage? = nil,
        defaults: UserDefaults = .standard
    ) -> String {
        let lang = language ?? AppLanguage.current(from: defaults)
        let n = steps.formatted(.number)
        let formattedDate = date.formatted(
            Date.FormatStyle(date: .abbreviated, time: .shortened).locale(lang.locale)
        )
        switch lang {
        case .english: return "\(n) steps added (\(formattedDate))"
        case .traditionalChinese: return "已於 \(formattedDate) 新增 \(n) 步"
        case .japanese: return "\(formattedDate) に \(n) 歩を追加しました"
        case .korean: return "\(formattedDate)에 \(n) 걸음 추가됨"
        }
    }

    static func savedQuickPreset(_ amount: Int, language: AppLanguage) -> String {
        let n = amount.formatted(.number)
        switch language {
        case .english: return "Saved \(n) preset"
        case .traditionalChinese: return "已儲存 \(n) 步預設"
        case .japanese: return "\(n) 歩のプリセットを保存しました"
        case .korean: return "\(n) 걸음 프리셋 저장됨"
        }
    }

    static func updatedQuickPreset(_ amount: Int, language: AppLanguage) -> String {
        let n = amount.formatted(.number)
        switch language {
        case .english: return "Updated to \(n)"
        case .traditionalChinese: return "已更新為 \(n) 步"
        case .japanese: return "\(n) 歩に更新しました"
        case .korean: return "\(n) 걸음으로 업데이트됨"
        }
    }

    static func removedQuickPreset(_ amount: Int, language: AppLanguage) -> String {
        let n = amount.formatted(.number)
        switch language {
        case .english: return "Removed \(n) preset"
        case .traditionalChinese: return "已移除 \(n) 步預設"
        case .japanese: return "\(n) 歩のプリセットを削除しました"
        case .korean: return "\(n) 걸음 프리셋 삭제됨"
        }
    }

    static func deleteQuickPresetLabel(_ amount: Int, language: AppLanguage) -> String {
        let n = amount.formatted(.number)
        switch language {
        case .english: return "Delete \(n) preset"
        case .traditionalChinese: return "刪除 \(n) 步預設"
        case .japanese: return "\(n) 歩のプリセットを削除"
        case .korean: return "\(n) 걸음 프리셋 삭제"
        }
    }

    static func maxSetToast(_ amount: Int, language: AppLanguage) -> String {
        let n = amount.formatted(.number)
        switch language {
        case .english: return "Max set to \(n)"
        case .traditionalChinese: return "上限已設為 \(n) 步"
        case .japanese: return "上限を \(n) 歩に設定しました"
        case .korean: return "상한이 \(n) 걸음으로 설정됨"
        }
    }

    static func savedNamedPreset(_ name: String, language: AppLanguage) -> String {
        switch language {
        case .english: return "Saved \"\(name)\""
        case .traditionalChinese: return "已儲存「\(name)」"
        case .japanese: return "「\(name)」を保存しました"
        case .korean: return "\"\(name)\" 저장됨"
        }
    }

    static func updatedNamedPreset(_ name: String, language: AppLanguage) -> String {
        switch language {
        case .english: return "Updated \"\(name)\""
        case .traditionalChinese: return "已更新「\(name)」"
        case .japanese: return "「\(name)」を更新しました"
        case .korean: return "\"\(name)\" 업데이트됨"
        }
    }

    static func removedNamedPreset(_ name: String, language: AppLanguage) -> String {
        switch language {
        case .english: return "Removed \"\(name)\""
        case .traditionalChinese: return "已移除「\(name)」"
        case .japanese: return "「\(name)」を削除しました"
        case .korean: return "\"\(name)\" 삭제됨"
        }
    }

    static func deleteNamedPresetLabel(_ name: String, language: AppLanguage) -> String {
        switch language {
        case .english: return "Delete \(name) preset"
        case .traditionalChinese: return "刪除\(name)預設"
        case .japanese: return "\(name) プリセットを削除"
        case .korean: return "\(name) 프리셋 삭제"
        }
    }

    static func walkPresetMetrics(minutes: Int, pace: Int, language: AppLanguage) -> String {
        switch language {
        case .english: return "\(minutes)m · \(pace) spm"
        case .traditionalChinese: return "\(minutes) 分 · \(pace) 步/分"
        case .japanese: return "\(minutes)分 · \(pace) 歩/分"
        case .korean: return "\(minutes)분 · \(pace) 보/분"
        }
    }

    static func endsAt(_ formattedTime: String, language: AppLanguage) -> String {
        switch language {
        case .english: return "Ends \(formattedTime)"
        case .traditionalChinese: return "預計 \(formattedTime) 結束"
        case .japanese: return "\(formattedTime) に終了予定"
        case .korean: return "\(formattedTime) 종료 예정"
        }
    }

    static func walkStoppedSaved(_ steps: Int, language: AppLanguage) -> String {
        let n = steps.formatted(.number)
        switch language {
        case .english: return "Walk stopped · \(n) steps saved"
        case .traditionalChinese: return "已停止步行 · 已寫入 \(n) 步"
        case .japanese: return "停止しました · \(n) 歩を保存"
        case .korean: return "중지됨 · \(n) 걸음 저장됨"
        }
    }

    static func walkStopRemainingMessage(_ logged: Int, language: AppLanguage) -> String {
        let n = logged.formatted(.number)
        switch language {
        case .english: return "\(n) steps already saved to Apple Health will remain recorded."
        case .traditionalChinese: return "已寫入 Apple 健康的 \(n) 步將會保留。"
        case .japanese: return "Apple ヘルスケアに保存済みの \(n) 歩はそのまま残ります。"
        case .korean: return "Apple 건강에 이미 저장된 \(n) 걸음은 그대로 유지됩니다."
        }
    }

    static func autoWalkCompleteBody(steps: Int, minutes: String, language: AppLanguage) -> String {
        let n = steps.formatted(.number)
        switch language {
        case .english: return "Successfully added \(n) steps over \(minutes) minutes."
        case .traditionalChinese: return "已在 \(minutes) 分鐘內成功寫入 \(n) 步。"
        case .japanese: return "\(minutes)分間で \(n) 歩を追加しました。"
        case .korean: return "\(minutes)분 동안 \(n) 걸음을 성공적으로 추가했습니다."
        }
    }

    static func remainingBeforeLimit(_ remaining: Int, language: AppLanguage) -> String {
        let n = remaining.formatted(.number)
        switch language {
        case .english: return "\(n) remaining before limit"
        case .traditionalChinese: return "距離上限還差 \(n) 步"
        case .japanese: return "上限まで残り \(n) 歩"
        case .korean: return "상한까지 \(n) 걸음 남음"
        }
    }

    static func shareOfLoggedSources(_ percent: Int, language: AppLanguage) -> String {
        switch language {
        case .english: return "\(percent)% of logged sources"
        case .traditionalChinese: return "佔所有紀錄來源 \(percent)%"
        case .japanese: return "記録ソース全体の \(percent)%"
        case .korean: return "전체 기록 소스의 \(percent)%"
        }
    }

    static func peakCallout(timeLabel: String, steps: Int, language: AppLanguage) -> String {
        let n = steps.formatted(.number)
        switch language {
        case .english: return "Peak \(timeLabel) · \(n) steps"
        case .traditionalChinese: return "尖峰 \(timeLabel) · \(n) 步"
        case .japanese: return "ピーク \(timeLabel) · \(n) 歩"
        case .korean: return "피크 \(timeLabel) · \(n) 걸음"
        }
    }

    static func weeklyAverageCallout(_ steps: Int, language: AppLanguage) -> String {
        let n = steps.formatted(.number)
        switch language {
        case .english: return "7-day avg · \(n) steps"
        case .traditionalChinese: return "7 日平均 · \(n) 步"
        case .japanese: return "7日平均 · \(n) 歩"
        case .korean: return "7일 평균 · \(n) 걸음"
        }
    }

    static func activeHoursValue(_ count: Int, language: AppLanguage) -> String {
        switch language {
        case .english: return "\(count)h"
        case .traditionalChinese: return "\(count) 小時"
        case .japanese: return "\(count)時間"
        case .korean: return "\(count)시간"
        }
    }

    static func distanceKm(_ km: Double, language: AppLanguage) -> String {
        let formatted = km.formatted(.number.precision(.fractionLength(1)))
        switch language {
        case .english, .japanese, .korean: return "\(formatted) km"
        case .traditionalChinese: return "\(formatted) 公里"
        }
    }

    static func caloriesKcal(_ kcal: Int, language: AppLanguage) -> String {
        let formatted = kcal.formatted(.number)
        switch language {
        case .english, .japanese, .korean: return "\(formatted) kcal"
        case .traditionalChinese: return "\(formatted) 大卡"
        }
    }

    static func percentOfLimit(_ percent: Int, language: AppLanguage) -> String {
        switch language {
        case .english: return "\(percent)% of limit"
        case .traditionalChinese: return "上限的 \(percent)%"
        case .japanese: return "上限の \(percent)%"
        case .korean: return "상한의 \(percent)%"
        }
    }

    static func everySeconds(_ seconds: Int, language: AppLanguage) -> String {
        switch language {
        case .english: return "Every \(seconds)s"
        case .traditionalChinese: return "每 \(seconds) 秒"
        case .japanese: return "\(seconds)秒ごと"
        case .korean: return "\(seconds)초마다"
        }
    }

    static func editCustomLabel(_ title: String, language: AppLanguage) -> String {
        switch language {
        case .english: return "Edit custom \(title)"
        case .traditionalChinese: return "編輯自訂\(title)"
        case .japanese: return "\(title)をカスタム編集"
        case .korean: return "\(title) 직접 편집"
        }
    }

    static func decreaseLabel(_ title: String, language: AppLanguage) -> String {
        switch language {
        case .english: return "Decrease \(title)"
        case .traditionalChinese: return "減少\(title)"
        case .japanese: return "\(title)を減らす"
        case .korean: return "\(title) 줄이기"
        }
    }

    static func increaseLabel(_ title: String, language: AppLanguage) -> String {
        switch language {
        case .english: return "Increase \(title)"
        case .traditionalChinese: return "增加\(title)"
        case .japanese: return "\(title)を増やす"
        case .korean: return "\(title) 늘리기"
        }
    }

    // MARK: - Core Error & HealthKit Parameterized Messages

    static func exceedsSingleCap(_ max: Int, language: AppLanguage? = nil) -> String {
        let lang = language ?? AppLanguage.current()
        let n = max.formatted(.number)
        switch lang {
        case .english: return "Step count cannot exceed the single-entry limit of \(n) steps."
        case .traditionalChinese: return "步數不可超過單次寫入上限 \(n) 步。"
        case .japanese: return "1回の追加上限（\(n) 歩）を超えることはできません。"
        case .korean: return "1회 입력 상한(\(n) 걸음)을 초과할 수 없습니다."
        }
    }

    static func dailyLimitExceeded(overage: Int, language: AppLanguage) -> String {
        let n = overage.formatted(.number)
        switch language {
        case .english:
            return "Daily Limit Reached!\nThis entry exceeds your maximum by \(n) steps."
        case .traditionalChinese:
            return "已達每日步數上限！\n本次寫入將超出您的上限 \(n) 步。"
        case .japanese:
            return "1日の上限に達しました！\nこの追加は上限を \(n) 歩超過します。"
        case .korean:
            return "일일 상한에 도달했습니다!\n이번 입력이 상한을 \(n) 걸음 초과합니다."
        }
    }

    static func thresholdWarning(percent: Int, current: Int, limit: Int, language: AppLanguage) -> String {
        let c = current.formatted(.number)
        let l = limit.formatted(.number)
        switch language {
        case .english:
            return "You have reached \(percent)% of your daily limit (\(c) / \(l) steps)."
        case .traditionalChinese:
            return "您已達到每日上限的 \(percent)%（\(c) / \(l) 步）。"
        case .japanese:
            return "1日の上限の \(percent)%（\(c) / \(l) 歩）に達しました。"
        case .korean:
            return "일일 상한의 \(percent)%(\(c) / \(l) 걸음)에 도달했습니다."
        }
    }

    static func stepsAdded(_ count: Int, language: AppLanguage? = nil) -> String {
        let lang = language ?? AppLanguage.current()
        let n = count.formatted(.number)
        switch lang {
        case .english: return "\(n) steps added"
        case .traditionalChinese: return "已新增 \(n) 步"
        case .japanese: return "\(n) 歩を追加しました"
        case .korean: return "\(n) 걸음 추가됨"
        }
    }

    static func deductedSteps(_ count: Int, approximate: Bool = false, language: AppLanguage? = nil) -> String {
        let lang = language ?? AppLanguage.current()
        let n = count.formatted(.number)
        if approximate {
            switch lang {
            case .english: return "Deducted ~\(n) steps"
            case .traditionalChinese: return "已扣除約 \(n) 步"
            case .japanese: return "約 \(n) 歩を差し引きました"
            case .korean: return "약 \(n) 걸음 차감됨"
            }
        }
        switch lang {
        case .english: return "Deducted \(n) steps"
        case .traditionalChinese: return "已扣除 \(n) 步"
        case .japanese: return "\(n) 歩を差し引きました"
        case .korean: return "\(n) 걸음 차감됨"
        }
    }

    static func noPastEntries(appName: String, language: AppLanguage? = nil) -> String {
        let lang = language ?? AppLanguage.current()
        switch lang {
        case .english: return "No past \(appName) entries found to delete."
        case .traditionalChinese: return "找不到先前由 \(appName) 紀錄的步數可扣除。"
        case .japanese: return "削除できる \(appName) の過去の記録が見つかりません。"
        case .korean: return "삭제할 \(appName)의 이전 기록을 찾을 수 없습니다."
        }
    }

    static func errorPrefix(_ detail: String, language: AppLanguage? = nil) -> String {
        let lang = language ?? AppLanguage.current()
        switch lang {
        case .english: return "Error: \(detail)"
        case .traditionalChinese: return "錯誤：\(detail)"
        case .japanese: return "エラー：\(detail)"
        case .korean: return "오류: \(detail)"
        }
    }

    static func invalidPresetAmountRange(_ range: ClosedRange<Int>, language: AppLanguage? = nil) -> String {
        let lang = language ?? AppLanguage.current()
        let lo = range.lowerBound.formatted(.number)
        let hi = range.upperBound.formatted(.number)
        switch lang {
        case .english: return "Enter a step count between \(lo) and \(hi)."
        case .traditionalChinese: return "請輸入 \(lo) 到 \(hi) 之間的步數。"
        case .japanese: return "\(lo) ～ \(hi) の範囲で歩数を入力してください。"
        case .korean: return "\(lo)에서 \(hi) 사이의 걸음 수를 입력하세요."
        }
    }

    static func duplicatePresetAmount(_ amount: Int, language: AppLanguage? = nil) -> String {
        let lang = language ?? AppLanguage.current()
        let n = amount.formatted(.number)
        switch lang {
        case .english: return "\(n) steps is already in your presets."
        case .traditionalChinese: return "\(n) 步已在您的預設清單中。"
        case .japanese: return "\(n) 歩はすでにプリセットに登録されています。"
        case .korean: return "\(n) 걸음은 이미 프리셋에 있습니다."
        }
    }

    static func quickPresetCapReached(_ max: Int, language: AppLanguage? = nil) -> String {
        let lang = language ?? AppLanguage.current()
        switch lang {
        case .english: return "You can save up to \(max) quick presets."
        case .traditionalChinese: return "最多只能儲存 \(max) 組快速預設。"
        case .japanese: return "クイックプリセットは最大 \(max) 件まで保存できます。"
        case .korean: return "빠른 프리셋은 최대 \(max)개까지 저장할 수 있습니다."
        }
    }

    static func walkPresetTitleTooLong(_ max: Int, language: AppLanguage? = nil) -> String {
        let lang = language ?? AppLanguage.current()
        switch lang {
        case .english: return "Preset title must be \(max) characters or fewer."
        case .traditionalChinese: return "預設名稱不可超過 \(max) 個字元。"
        case .japanese: return "プリセット名は \(max) 文字以内で入力してください。"
        case .korean: return "프리셋 이름은 \(max)자 이하로 입력하세요."
        }
    }

    static func walkPresetInvalidDuration(_ range: ClosedRange<Int>, language: AppLanguage? = nil) -> String {
        let lang = language ?? AppLanguage.current()
        switch lang {
        case .english: return "Duration must be between \(range.lowerBound) and \(range.upperBound) minutes."
        case .traditionalChinese: return "時長必須介於 \(range.lowerBound) 到 \(range.upperBound) 分鐘之間。"
        case .japanese: return "時間は \(range.lowerBound) ～ \(range.upperBound) 分の範囲で入力してください。"
        case .korean: return "시간은 \(range.lowerBound)분에서 \(range.upperBound)분 사이로 입력하세요."
        }
    }

    static func walkPresetInvalidPace(_ range: ClosedRange<Int>, language: AppLanguage? = nil) -> String {
        let lang = language ?? AppLanguage.current()
        switch lang {
        case .english: return "Pace must be between \(range.lowerBound) and \(range.upperBound) steps/min."
        case .traditionalChinese: return "步頻必須介於 \(range.lowerBound) 到 \(range.upperBound) 步/分之間。"
        case .japanese: return "ペースは \(range.lowerBound) ～ \(range.upperBound) 歩/分の範囲で入力してください。"
        case .korean: return "페이스는 \(range.lowerBound)에서 \(range.upperBound) 보/분 사이로 입력하세요."
        }
    }

    static func walkPresetCapReached(_ max: Int, language: AppLanguage? = nil) -> String {
        let lang = language ?? AppLanguage.current()
        switch lang {
        case .english: return "You can save up to \(max) presets."
        case .traditionalChinese: return "最多只能儲存 \(max) 組預設。"
        case .japanese: return "プリセットは最大 \(max) 件まで保存できます。"
        case .korean: return "프리셋은 최대 \(max)개까지 저장할 수 있습니다."
        }
    }

    // MARK: - Static String Catalog

    private struct Entry {
        let en: String
        let zhHant: String
        let ja: String
        let ko: String
    }

    private static func translations(for key: L10nKey) -> Entry {
        switch key {
        case .tabQuick:
            return Entry(en: "Quick", zhHant: "快速", ja: "クイック", ko: "빠른 입력")
        case .tabAutoWalk:
            return Entry(en: "Auto Walk", zhHant: "自動步行", ja: "オートウォーク", ko: "자동 걷기")
        case .tabStats:
            return Entry(en: "Stats", zhHant: "統計", ja: "統計", ko: "통계")
        case .tabSettings:
            return Entry(en: "Settings", zhHant: "設定", ja: "設定", ko: "설정")

        case .stepsUnit:
            return Entry(en: "steps", zhHant: "步", ja: "歩", ko: "걸음")
        case .minUnit:
            return Entry(en: "min", zhHant: "分", ja: "分", ko: "분")
        case .spmUnit:
            return Entry(en: "spm", zhHant: "步/分", ja: "歩/分", ko: "보/분")
        case .add:
            return Entry(en: "Add", zhHant: "新增", ja: "追加", ko: "추가")
        case .edit:
            return Entry(en: "Edit", zhHant: "編輯", ja: "編集", ko: "편집")
        case .done:
            return Entry(en: "Done", zhHant: "完成", ja: "完了", ko: "완료")
        case .reset:
            return Entry(en: "Reset", zhHant: "重設", ja: "リセット", ko: "초기화")
        case .cancel:
            return Entry(en: "Cancel", zhHant: "取消", ja: "キャンセル", ko: "취소")
        case .ok:
            return Entry(en: "OK", zhHant: "好", ja: "OK", ko: "확인")
        case .notice:
            return Entry(en: "Notice", zhHant: "提示", ja: "お知らせ", ko: "알림")
        case .custom:
            return Entry(en: "Custom", zhHant: "自訂", ja: "カスタム", ko: "직접 설정")
        case .successFallback:
            return Entry(en: "Success!", zhHant: "操作成功！", ja: "完了しました！", ko: "완료되었습니다!")
        case .unknownError:
            return Entry(
                en: "An unknown error occurred.", zhHant: "發生未知錯誤。", ja: "不明なエラーが発生しました。", ko: "알 수 없는 오류가 발생했습니다.")
        case .switchToLightTheme:
            return Entry(en: "Switch to Light Theme", zhHant: "切換為淺色主題", ja: "ライトテーマに切り替え", ko: "라이트 테마로 전환")
        case .switchToDarkTheme:
            return Entry(en: "Switch to Dark Theme", zhHant: "切換為深色主題", ja: "ダークテーマに切り替え", ko: "다크 테마로 전환")

        case .quickSubtitleAdd:
            return Entry(
                en: "Instant Apple Health step control",
                zhHant: "即時管理 Apple 健康步數",
                ja: "Apple ヘルスケアの歩数をすぐに管理",
                ko: "Apple 건강 걸음 수를 즉시 관리"
            )
        case .quickSubtitleDeduct:
            return Entry(
                en: "Safely remove app-logged steps",
                zhHant: "安全扣除本 App 紀錄的步數",
                ja: "このアプリで記録した歩数を安全に差し引く",
                ko: "앱에서 기록한 걸음 수를 안전하게 차감"
            )
        case .todayBadge:
            return Entry(en: "TODAY", zhHant: "今日", ja: "今日", ko: "오늘")
        case .addSteps:
            return Entry(en: "Add Steps", zhHant: "新增步數", ja: "歩数を追加", ko: "걸음 추가")
        case .deduct:
            return Entry(en: "Deduct", zhHant: "扣除", ja: "差し引く", ko: "차감")
        case .quickPresets:
            return Entry(en: "Quick Presets", zhHant: "快速預設", ja: "クイックプリセット", ko: "빠른 프리셋")
        case .customAmount:
            return Entry(en: "Custom Amount", zhHant: "自訂步數", ja: "カスタム歩数", ko: "직접 입력")
        case .noSavedPresets:
            return Entry(
                en: "No saved presets yet.",
                zhHant: "尚無已儲存的預設。",
                ja: "保存されたプリセットがありません。",
                ko: "저장된 프리셋이 없습니다."
            )
        case .restoreDefaults:
            return Entry(en: "Restore Defaults", zhHant: "還原預設值", ja: "初期設定に戻す", ko: "기본값 복원")
        case .defaultsRestored:
            return Entry(
                en: "Default presets restored",
                zhHant: "已還原預設值",
                ja: "初期プリセットを復元しました",
                ko: "기본 프리셋이 복원되었습니다"
            )
        case .editPreset:
            return Entry(en: "Edit Preset", zhHant: "編輯預設", ja: "プリセットを編集", ko: "프리셋 편집")
        case .deletePreset:
            return Entry(en: "Delete Preset", zhHant: "刪除預設", ja: "プリセットを削除", ko: "프리셋 삭제")
        case .confirmAction:
            return Entry(en: "Confirm Action", zhHant: "確認操作", ja: "操作の確認", ko: "작업 확인")
        case .singleInjectionLimit:
            return Entry(en: "Single Entry Limit", zhHant: "單次紀錄上限", ja: "1回の追加上限", ko: "1회 입력 상한")
        case .customAmountMaxHeader:
            return Entry(en: "Custom Amount Maximum", zhHant: "自訂步數上限", ja: "カスタム歩数の上限", ko: "직접 입력 상한")
        case .saveLimit:
            return Entry(en: "Save Limit", zhHant: "儲存上限", ja: "上限を保存", ko: "상한 저장")
        case .newQuickPreset:
            return Entry(en: "New Quick Preset", zhHant: "新增快速預設", ja: "新規クイックプリセット", ko: "새 빠른 프리셋")
        case .editQuickPreset:
            return Entry(en: "Edit Quick Preset", zhHant: "編輯快速預設", ja: "クイックプリセットを編集", ko: "빠른 프리셋 편집")
        case .presetStepCount:
            return Entry(en: "Preset Step Count", zhHant: "預設步數", ja: "プリセット歩数", ko: "프리셋 걸음 수")
        case .presetAmountPlaceholder:
            return Entry(en: "e.g. 2500", zhHant: "例如 2500", ja: "例: 2500", ko: "예: 2500")
        case .addPreset:
            return Entry(en: "Add Preset", zhHant: "新增預設", ja: "プリセットを追加", ko: "프리셋 추가")
        case .saveChanges:
            return Entry(en: "Save Changes", zhHant: "儲存變更", ja: "変更を保存", ko: "변경사항 저장")

        case .autoWalkTitle:
            return Entry(en: "Auto Walk", zhHant: "自動步行", ja: "オートウォーク", ko: "자동 걷기")
        case .autoWalkSubtitle:
            return Entry(
                en: "Timed manual walking step logger",
                zhHant: "定時手動步行步數紀錄",
                ja: "タイマー連動の手動ウォーキング記録",
                ko: "타이머 기반 수동 걷기 걸음 수 기록"
            )
        case .statusReady:
            return Entry(en: "Ready", zhHant: "就緒", ja: "待機中", ko: "준비")
        case .statusWalking:
            return Entry(en: "Walking", zhHant: "步行中", ja: "歩行中", ko: "걷는 중")
        case .statusPaused:
            return Entry(en: "Paused", zhHant: "已暫停", ja: "一時停止", ko: "일시정지")
        case .presetsHeader:
            return Entry(en: "Presets", zhHant: "步行預設", ja: "プリセット", ko: "프리셋")
        case .parametersHeader:
            return Entry(en: "Parameters", zhHant: "步行參數", ja: "パラメータ", ko: "설정값")
        case .duration:
            return Entry(en: "Duration", zhHant: "時長", ja: "時間", ko: "시간")
        case .pace:
            return Entry(en: "Pace", zhHant: "步頻", ja: "ペース", ko: "페이스")
        case .humanizePace:
            return Entry(en: "Humanize Pace", zhHant: "擬真步頻", ja: "自然なペース変動", ko: "자연스러운 페이스")
        case .humanizeSubtitle:
            return Entry(
                en: "±15% natural batch variance",
                zhHant: "每批次 ±15% 自然波動",
                ja: "バッチごとに ±15% の自然な揺らぎを追加",
                ko: "배치마다 ±15% 자연스러운 변동 적용"
            )
        case .keepScreenAwake:
            return Entry(
                en: "Keep Screen Awake",
                zhHant: "保持螢幕恆亮",
                ja: "画面をスリープしない",
                ko: "화면 켜짐 유지"
            )
        case .keepScreenAwakeSubtitle:
            return Entry(
                en: "Prevent display lock while timer runs",
                zhHant: "計時器運行時避免螢幕自動鎖定",
                ja: "タイマー実行中の自動ロックを防止",
                ko: "타이머 실행 중 화면 자동 잠금 방지"
            )
        case .walkOptions:
            return Entry(
                en: "Options",
                zhHant: "進階選項",
                ja: "オプション",
                ko: "옵션"
            )
        case .walkOptionHumanizeShort:
            return Entry(
                en: "Humanize",
                zhHant: "擬真步頻",
                ja: "ペース変動",
                ko: "자연 보폭"
            )
        case .walkOptionAwakeShort:
            return Entry(
                en: "Awake",
                zhHant: "螢幕恆亮",
                ja: "スリープ防止",
                ko: "화면 유지"
            )
        case .walkOptionsOff:
            return Entry(
                en: "Off",
                zhHant: "關閉",
                ja: "オフ",
                ko: "꺼짐"
            )
        case .estimatedTotal:
            return Entry(en: "Estimated Total", zhHant: "預估總步數", ja: "予想合計歩数", ko: "예상 총 걸음 수")
        case .startWalk:
            return Entry(en: "Start Walk", zhHant: "開始步行", ja: "開始", ko: "걷기 시작")
        case .pause:
            return Entry(en: "Pause", zhHant: "暫停", ja: "一時停止", ko: "일시정지")
        case .resume:
            return Entry(en: "Resume", zhHant: "繼續", ja: "再開", ko: "재개")
        case .stop:
            return Entry(en: "Stop", zhHant: "停止", ja: "停止", ko: "중지")
        case .stopAutoWalkTitle:
            return Entry(en: "Stop Auto Walk?", zhHant: "停止自動步行？", ja: "オートウォークを停止しますか？", ko: "자동 걷기를 중지할까요?")
        case .keepWalking:
            return Entry(en: "Keep Walking", zhHant: "繼續步行", ja: "歩き続ける", ko: "계속 걷기")
        case .stopWalk:
            return Entry(en: "Stop Walk", zhHant: "停止步行", ja: "停止する", ko: "걷기 중지")
        case .walkStopped:
            return Entry(en: "Walk stopped", zhHant: "已停止步行", ja: "停止しました", ko: "걷기가 중지되었습니다")
        case .endSessionPrompt:
            return Entry(
                en: "End the current Auto Walk session?",
                zhHant: "確定要結束目前的自動步行嗎？",
                ja: "現在のオートウォークを終了しますか？",
                ko: "현재 자동 걷기 세션을 종료하시겠습니까?"
            )
        case .safeguardTriggered:
            return Entry(en: "Safeguard Triggered", zhHant: "已觸發安全防護", ja: "セーフガード作動", ko: "안전 제한 작동")
        case .approachingLimit:
            return Entry(en: "Approaching Limit", zhHant: "接近每日上限", ja: "上限に近づいています", ko: "일일 상한 근접")
        case .continueWalking:
            return Entry(en: "Continue Walking", zhHant: "繼續步行", ja: "続行する", ko: "계속 걷기")
        case .stopTimer:
            return Entry(en: "Stop Timer", zhHant: "停止計時", ja: "タイマーを停止", ko: "타이머 중지")
        case .newPreset:
            return Entry(en: "New Preset", zhHant: "新增預設", ja: "新規プリセット", ko: "새 프리셋")
        case .editPresetTitle:
            return Entry(en: "Edit Preset", zhHant: "編輯預設", ja: "プリセットを編集", ko: "프리셋 편집")
        case .presetTitleHeader:
            return Entry(en: "Preset Title", zhHant: "預設名稱", ja: "プリセット名", ko: "프리셋 이름")
        case .presetTitlePlaceholder:
            return Entry(en: "e.g. Evening Walk", zhHant: "例如：傍晚散步", ja: "例: 夕方の散歩", ko: "예: 저녁 산책")
        case .iconHeader:
            return Entry(en: "Icon", zhHant: "圖示", ja: "アイコン", ko: "아이콘")
        case .walkParametersHeader:
            return Entry(en: "Walk Parameters", zhHant: "步行參數", ja: "歩行パラメータ", ko: "걷기 설정값")
        case .failedInjectSteps:
            return Entry(en: "Failed to log steps.", zhHant: "紀錄步數失敗。", ja: "歩数の追加に失敗しました。", ko: "걸음 수 추가에 실패했습니다.")
        case .autoWalkCompleteTitle:
            return Entry(en: "Auto Walk Complete!", zhHant: "自動步行已完成！", ja: "オートウォーク完了！", ko: "자동 걷기 완료!")

        case .statsTodayTitle:
            return Entry(en: "Today", zhHant: "今日步數", ja: "今日", ko: "오늘")
        case .refreshTodaySteps:
            return Entry(en: "Refresh Today's Steps", zhHant: "重新整理今日步數", ja: "今日の歩数を更新", ko: "오늘 걸음 수 새로고침")
        case .loadingHealthData:
            return Entry(
                en: "Loading HealthKit data…",
                zhHant: "正在載入健康資料…",
                ja: "ヘルスケアデータを読み込み中…",
                ko: "건강 데이터를 불러오는 중…"
            )
        case .appleHealthTotal:
            return Entry(en: "Apple Health Total", zhHant: "Apple 健康總計", ja: "Apple ヘルスケア合計", ko: "Apple 건강 합계")
        case .dailyCeilingReached:
            return Entry(en: "Daily ceiling reached", zhHant: "已達每日上限", ja: "1日の上限に達しました", ko: "일일 상한 도달")
        case .dataSources:
            return Entry(en: "Data Sources", zhHant: "資料來源", ja: "データソース", ko: "데이터 소스")
        case .noStepDataToday:
            return Entry(
                en: "No step data recorded today",
                zhHant: "今日尚無步數紀錄",
                ja: "今日の歩数データはありません",
                ko: "오늘 기록된 걸음 데이터가 없습니다"
            )
        case .emptyStatsHint:
            return Entry(
                en: "Add steps from Quick or start an Auto Walk.",
                zhHant: "可從「快速」新增步數，或開始「自動步行」。",
                ja: "「クイック」から追加するか「オートウォーク」を開始してください。",
                ko: "「빠른 입력」에서 추가하거나 「자동 걷기」를 시작하세요."
            )
        case .appBadge:
            return Entry(en: "App", zhHant: "本 App", ja: "アプリ", ko: "앱")
        case .activityTimeline:
            return Entry(en: "Activity Timeline", zhHant: "步數時間軸", ja: "歩数タイムライン", ko: "활동 타임라인")
        case .chartHourly:
            return Entry(en: "Hours", zhHant: "小時", ja: "時間別", ko: "시간별")
        case .chartLastHour:
            return Entry(en: "60 Min", zhHant: "近 60 分", ja: "直近60分", ko: "최근 60분")
        case .chartSevenDays:
            return Entry(en: "7 Days", zhHant: "近 7 天", ja: "7日間", ko: "7일")
        case .cumulativePace:
            return Entry(en: "Cumulative Today", zhHant: "今日累積曲線", ja: "今日の累積推移", ko: "오늘 누적 추이")
        case .estDistance:
            return Entry(en: "Distance", zhHant: "預估距離", ja: "推定距離", ko: "예상 거리")
        case .estEnergy:
            return Entry(en: "Energy", zhHant: "預估熱量", ja: "消費目安", ko: "예상 열량")
        case .activeHours:
            return Entry(en: "Active", zhHant: "活躍時數", ja: "活動時間", ko: "활동 시간")
        case .dailyLimitLine:
            return Entry(en: "Limit", zhHant: "上限", ja: "上限", ko: "상한")
        case .noActivityInRange:
            return Entry(
                en: "No activity in this window",
                zhHant: "此時段尚無步數紀錄",
                ja: "この期間の記録はありません",
                ko: "이 기간에 기록된 활동이 없습니다"
            )
        case .tapBarToInspect:
            return Entry(
                en: "Tap or drag bars to inspect",
                zhHant: "點擊或滑動長條查看明細",
                ja: "バーをタップ・ドラッグして詳細表示",
                ko: "막대를 탭하거나 드래그하여 확인"
            )
        case .allSources:
            return Entry(en: "All Sources", zhHant: "全部來源", ja: "すべてのソース", ko: "전체 소스")

        case .settingsTitle:
            return Entry(en: "Settings", zhHant: "設定", ja: "設定", ko: "설정")
        case .settingsSubtitle:
            return Entry(
                en: "Theme, language, safeguards, and Live Activity",
                zhHant: "外觀、語言、安全防護與即時動態",
                ja: "テーマ、言語、セーフガード、ライブアクティビティ",
                ko: "테마, 언어, 안전 제한 및 실시간 현황"
            )
        case .appearanceAndLanguage:
            return Entry(en: "Appearance & Language", zhHant: "外觀與語言", ja: "外観と言語", ko: "화면 및 언어")
        case .darkTheme:
            return Entry(en: "Dark Theme", zhHant: "深色主題", ja: "ダークテーマ", ko: "다크 테마")
        case .darkThemeActive:
            return Entry(
                en: "Obsidian dark surface active",
                zhHant: "目前已啟用深色曜石介面",
                ja: "ダークサーフェスが有効です",
                ko: "다크 모드가 활성화되어 있습니다"
            )
        case .lightThemeActive:
            return Entry(
                en: "Pure white light theme active",
                zhHant: "目前已啟用純白淺色介面",
                ja: "ピュアホワイトテーマが有効です",
                ko: "라이트 모드가 활성화되어 있습니다"
            )
        case .language:
            return Entry(en: "Language", zhHant: "顯示語言", ja: "言語", ko: "언어")
        case .languageSubtitle:
            return Entry(
                en: "Switches immediately without restart",
                zhHant: "即時切換介面語言，無須重啟",
                ja: "再起動せずに即座に切り替わります",
                ko: "앱 재시작 없이 즉시 변경됩니다"
            )
        case .safetySafeguards:
            return Entry(en: "Safety Safeguards", zhHant: "安全防護", ja: "セーフガード", ko: "안전 제한")
        case .dailyMaximum:
            return Entry(en: "Daily Maximum", zhHant: "每日步數上限", ja: "1日の上限", ko: "일일 최대치")
        case .dailyMaximumSubtitle:
            return Entry(
                en: "Block entries above your daily cap",
                zhHant: "超過每日上限時阻擋寫入",
                ja: "1日の上限を超える追加をブロック",
                ko: "일일 상한을 초과하는 입력 차단"
            )
        case .dailyStepLimit:
            return Entry(en: "Daily Step Limit", zhHant: "每日上限數值", ja: "1日の歩数上限", ko: "일일 걸음 상한")
        case .dailyStepLimitSubtitle:
            return Entry(
                en: "Tap Custom to enter any daily cap (1,000–500,000)",
                zhHant: "點擊「自訂」可輸入任意每日上限（1,000–500,000）",
                ja: "「カスタム」から任意の値を入力可能（1,000～500,000）",
                ko: "「직접 설정」을 눌러 원하는 상한 입력 (1,000–500,000)"
            )
        case .customDailyMaxHeader:
            return Entry(en: "Custom Daily Maximum", zhHant: "自訂每日步數上限", ja: "カスタム1日上限", ko: "일일 상한 직접 설정")
        case .saveDailyLimit:
            return Entry(en: "Save Daily Limit", zhHant: "儲存每日上限", ja: "1日の上限を保存", ko: "일일 상한 저장")
        case .approachWarning:
            return Entry(en: "Approach Warning", zhHant: "接近上限提醒", ja: "上限接近アラート", ko: "상한 근접 알림")
        case .approachWarningSubtitle:
            return Entry(
                en: "Alert before reaching your daily limit",
                zhHant: "接近每日上限時跳出提示",
                ja: "1日の上限に達する前に通知",
                ko: "일일 상한에 도달하기 전에 알림 표시"
            )
        case .warningThreshold:
            return Entry(en: "Warning Threshold", zhHant: "提醒門檻", ja: "通知しきい値", ko: "알림 임계값")
        case .singleLimitSubtitle:
            return Entry(
                en: "Maximum steps per Quick Log or Shortcut (default 50,000)",
                zhHant: "快速紀錄與捷徑的單次最高步數（預設 50,000）",
                ja: "クイック追加・ショートカットの1回あたりの上限（初期値 50,000）",
                ko: "빠른 입력 및 단축어의 1회 최대 걸음 수 (기본값 50,000)"
            )
        case .customSingleCapHeader:
            return Entry(
                en: "Custom Single-Entry Cap", zhHant: "自訂單次紀錄上限", ja: "1回の追加上限をカスタム", ko: "1회 입력 상한 직접 설정")
        case .saveInjectionLimit:
            return Entry(en: "Save Entry Limit", zhHant: "儲存單次上限", ja: "上限を保存", ko: "상한 저장")
        case .lockScreenAndIsland:
            return Entry(
                en: "Lock Screen & Dynamic Island",
                zhHant: "鎖定畫面與動態島",
                ja: "ロック画面とDynamic Island",
                ko: "잠금 화면 및 Dynamic Island"
            )
        case .liveActivity:
            return Entry(en: "Live Activity", zhHant: "即時動態", ja: "ライブアクティビティ", ko: "실시간 현황")
        case .liveActivitySubtitle:
            return Entry(
                en: "Track active Auto Walk sessions on the Lock Screen",
                zhHant: "在鎖定畫面即時追蹤進行中的自動步行",
                ja: "ロック画面で進行中のオートウォークを表示",
                ko: "잠금 화면에서 진행 중인 자동 걷기 확인"
            )
        case .refreshInterval:
            return Entry(en: "Refresh Interval", zhHant: "更新頻率", ja: "更新間隔", ko: "업데이트 주기")
        case .about:
            return Entry(en: "About", zhHant: "關於", ja: "アプリ情報", ko: "정보")
        case .appLabel:
            return Entry(en: "App", zhHant: "應用程式", ja: "アプリ", ko: "앱")
        case .versionLabel:
            return Entry(en: "Version", zhHant: "版本", ja: "バージョン", ko: "버전")
        case .privacyPolicy:
            return Entry(
                en: "Privacy Policy",
                zhHant: "隱私權政策",
                ja: "プライバシーポリシー",
                ko: "개인정보 처리방침"
            )
        case .privacyPolicySubtitle:
            return Entry(
                en: "100% on-device · Zero data collection",
                zhHant: "100% 裝置本機運算 · 零資料收集",
                ja: "100% デバイス内完結・データ収集なし",
                ko: "100% 기기 내 처리 · 데이터 수집 없음"
            )
        case .privacyBadgeTitle:
            return Entry(
                en: "Your Health Data Stays on Your iPhone",
                zhHant: "您的健康資料只保留在您的 iPhone 上",
                ja: "ヘルスケアデータは iPhone 内にとどまります",
                ko: "건강 데이터는 사용자의 iPhone에만 보관됩니다"
            )
        case .privacyBadgeSubtitle:
            return Entry(
                en: "GaitFit has no accounts, no cloud servers, no analytics, and zero third-party SDKs.",
                zhHant: "GaitFit 不需要帳號、沒有雲端伺服器、不含分析追蹤，且完全不使用第三方 SDK。",
                ja: "GaitFit にはアカウント、クラウドサーバー、解析ツール、サードパーティ製 SDK が一切ありません。",
                ko: "GaitFit은 계정, 클라우드 서버, 분석 도구 및 서드파티 SDK를 전혀 사용하지 않습니다."
            )
        case .privacySectionOnDeviceTitle:
            return Entry(
                en: "100% On-Device Processing",
                zhHant: "100% 裝置本機處理",
                ja: "完全なデバイス内処理",
                ko: "100% 기기 내 처리"
            )
        case .privacySectionOnDeviceBody:
            return Entry(
                en: "All step entries, presets, preferences, and charts stay locally on your device. "
                    + "GaitFit makes zero network requests.",
                zhHant: "所有步數紀錄、預設值、偏好設定與統計圖表皆僅在您的裝置本機計算與儲存。GaitFit 不會發送任何網路連線請求。",
                ja: "すべての歩数記録、プリセット、設定、グラフはデバイス内でのみ処理・保存されます。ネットワーク通信は一切行いません。",
                ko: "모든 걸음 수 기록, 프리셋, 설정 및 차트는 기기 내에서만 계산되고 저장됩니다. 네트워크 요청을 전혀 수행하지 않습니다."
            )
        case .privacySectionHealthKitTitle:
            return Entry(
                en: "Apple Health (HealthKit) Usage",
                zhHant: "Apple 健康（HealthKit）資料使用方式",
                ja: "Apple ヘルスケア（HealthKit）の利用",
                ko: "Apple 건강(HealthKit) 사용 안내"
            )
        case .privacySectionHealthKitBody:
            return Entry(
                en: "GaitFit requests Step Count access strictly to display statistics, enforce safety limits, "
                    + "and save entries you initiate. HealthKit data is never shared, sold, or used for ads.",
                zhHant: "GaitFit 僅在您明確操作時存取步數讀寫權限，用於顯示活動統計、套用每日安全上限，以及儲存您主動建立的步數紀錄。"
                    + "健康資料絕不會與第三方共享、販售，或用於廣告行銷。",
                ja: "GaitFit は、アクティビティ統計の表示、上限セーフガードの適用、およびユーザーが実行した歩数記録の保存のみを目的として"
                    + "歩数権限を使用します。ヘルスケアデータを第三者と共有・販売・広告利用することは一切ありません。",
                ko: "GaitFit은 활동 통계 표시, 안전 상한 적용 및 사용자가 요청한 걸음 수 저장을 위해서만 걸음 수 권한을 사용합니다. "
                    + "HealthKit 데이터는 제3자 공유, 판매 또는 광고에 절대 사용되지 않습니다."
            )
        case .privacySectionControlsTitle:
            return Entry(
                en: "Your Data Controls",
                zhHant: "您的資料控制權",
                ja: "データの管理と削除",
                ko: "데이터 제어 및 삭제"
            )
        case .privacySectionControlsBody:
            return Entry(
                en: "Delete GaitFit-created steps for any day or range in Settings > Erase GaitFit Steps "
                    + "without affecting iPhone or Apple Watch records, or revoke access in iOS Settings > Health.",
                zhHant: "您可隨時在「設定 > 清除 GaitFit 步數」中刪除由 GaitFit 建立的步數紀錄，完全不會影響 iPhone 或 Apple Watch 的步數；"
                    + "亦可隨時至 iOS「設定 > 健康」撤銷授權。",
                ja: "「設定 > GaitFit の歩数を消去」から iPhone や Apple Watch に影響せず削除でき、"
                    + "iOS の「設定 > ヘルスケア」からいつでも権限を取り消せます。",
                ko: "「설정 > GaitFit 걸음 수 지우기」에서 iPhone 또는 Apple Watch 기록에 영향 없이 삭제할 수 있으며, "
                    + "iOS 설정 > 건강에서 언제든지 권한을 철회할 수 있습니다."
            )
        case .privacySectionNoTrackingTitle:
            return Entry(
                en: "No Tracking or Advertising",
                zhHant: "零追蹤與無廣告",
                ja: "トラッキング・広告なし",
                ko: "추적 및 광고 없음"
            )
        case .privacySectionNoTrackingBody:
            return Entry(
                en: "GaitFit never tracks you across apps or websites, uses no advertising identifiers (IDFA), "
                    + "and stores preferences solely in local app storage (UserDefaults).",
                zhHant: "GaitFit 不會跨 App 或網站追蹤您的行為、不使用廣告識別碼（IDFA），僅將偏好設定儲存在本機儲存空間（UserDefaults）。",
                ja: "GaitFit はアプリや Web サイト間のトラッキングを行わず、広告識別子（IDFA）も使用しません。"
                    + "設定値はローカルストレージ（UserDefaults）にのみ保存されます。",
                ko: "GaitFit은 앱 또는 웹사이트 간 추적을 수행하지 않으며 광고 식별자(IDFA)를 사용하지 않습니다. "
                    + "환경설정은 로컬 앱 저장소(UserDefaults)에만 저장됩니다."
            )

        case .errorInvalidNumber:
            return Entry(
                en: "Please enter a valid number of steps.",
                zhHant: "請輸入有效的步數。",
                ja: "有効な歩数を入力してください。",
                ko: "유효한 걸음 수를 입력하세요."
            )
        case .errorNonPositive:
            return Entry(
                en: "Steps must be greater than 0.",
                zhHant: "步數必須大於 0。",
                ja: "歩数は 0 より大きい値を入力してください。",
                ko: "걸음 수는 0보다 커야 합니다."
            )
        case .errorEmptyTitle:
            return Entry(
                en: "Enter a preset title.",
                zhHant: "請輸入預設名稱。",
                ja: "プリセット名を入力してください。",
                ko: "프리셋 이름을 입력하세요."
            )
        case .errorHealthKitDenied:
            return Entry(
                en: "HealthKit write permission is denied. Enable it in Settings > Health > Data Access.",
                zhHant: "健康寫入權限已遭拒絕。請至「設定 > 健康 > 資料存取權」開啟。",
                ja: "ヘルスケアへの書き込み権限がありません。「設定 > ヘルスケア > データアクセス」で有効にしてください。",
                ko: "건강 데이터 쓰기 권한이 거부되었습니다. 설정 > 건강 > 데이터 접근에서 허용해 주세요."
            )
        case .errorHealthKitSaveFailed:
            return Entry(
                en: "Failed to save steps to HealthKit.",
                zhHant: "無法將步數儲存至 Apple 健康。",
                ja: "ヘルスケアへの歩数の保存に失敗しました。",
                ko: "Apple 건강에 걸음 수를 저장하지 못했습니다."
            )
        case .quickActionAddSubtitle:
            return Entry(
                en: "Add immediately to Apple Health",
                zhHant: "立即新增至 Apple 健康",
                ja: "Apple ヘルスケアにすぐ追加",
                ko: "Apple 건강에 바로 추가"
            )
        case .quickActionAutoWalkTitle:
            return Entry(
                en: "Auto Walk",
                zhHant: "自動步行",
                ja: "オートウォーク",
                ko: "자동 걷기"
            )
        case .quickActionAutoWalkSubtitle:
            return Entry(
                en: "Start timed walking step logger",
                zhHant: "開始定時步行步數紀錄",
                ja: "タイマー歩行記録を開始",
                ko: "타이머 걷기 기록 시작"
            )
        case .quickWhenNow:
            return Entry(
                en: "When: Now",
                zhHant: "時間：現在",
                ja: "日時：現在",
                ko: "시간: 지금"
            )
        case .quickResetToNow:
            return Entry(
                en: "Now",
                zhHant: "重設為現在",
                ja: "現在に戻す",
                ko: "지금으로"
            )
        case .quickTargetDateTime:
            return Entry(
                en: "Date & Time",
                zhHant: "日期與時間",
                ja: "日付と時刻",
                ko: "날짜 및 시간"
            )
        case .quickSpreadLabel:
            return Entry(
                en: "Distribution",
                zhHant: "寫入方式",
                ja: "記録方式",
                ko: "기록 방식"
            )
        case .quickSpreadInstant:
            return Entry(
                en: "Instant",
                zhHant: "單筆即時",
                ja: "一括記録",
                ko: "즉시 기록"
            )
        case .quickSpreadNaturalWalk:
            return Entry(
                en: "Natural Walk",
                zhHant: "自然步行分布",
                ja: "自然な歩行分散",
                ko: "자연스러운 걷기 분산"
            )
        case .quickSpreadInstantCaption:
            return Entry(
                en: "Saves one sample at the exact selected time.",
                zhHant: "在選定的時間點寫入單筆步數紀錄。",
                ja: "指定した時刻に 1 件の記録として保存します。",
                ko: "선택한 정확한 시간에 단일 기록으로 저장합니다."
            )
        case .quickSpreadNaturalWalkCaption:
            return Entry(
                en: "Spreads steps across realistic ~5-min chunks ending at the selected time.",
                zhHant: "將步數以約 5 分鐘為單位自然分散，結束於所選時間。",
                ja: "指定した時刻に終わるよう約5分間隔の自然な歩行として分散記録します。",
                ko: "선택한 시간에 끝나도록 약 5분 단위의 자연스러운 걷기 구간으로 분산 저장합니다."
            )
        case .quickAutoResetToNow:
            return Entry(
                en: "Auto-reset to Now",
                zhHant: "新增後自動切回現在",
                ja: "追加後に現在へ戻す",
                ko: "추가 후 자동으로 지금으로 재설정"
            )
        case .errorFutureDate:
            return Entry(
                en: "Future dates and times are not allowed.",
                zhHant: "無法寫入未來的日期或時間。",
                ja: "未来の日時は指定できません。",
                ko: "미래 날짜와 시간은 선택할 수 없습니다."
            )
        case .dataManagement:
            return Entry(
                en: "Data Management",
                zhHant: "資料管理",
                ja: "データ管理",
                ko: "데이터 관리"
            )
        case .eraseAppStepsTitle:
            return Entry(
                en: "Erase GaitFit Steps",
                zhHant: "清除 GaitFit 步數紀錄",
                ja: "GaitFit の歩数を消去",
                ko: "GaitFit 걸음 기록 지우기"
            )
        case .eraseAppStepsSubtitle:
            return Entry(
                en: "Remove app-logged steps for a day or period",
                zhHant: "刪除特定日期或區間內由本 App 建立的步數",
                ja: "指定した日や期間のアプリ記録を削除",
                ko: "특정 날짜나 기간의 앱 기록 걸음 수 삭제"
            )
        case .eraseButtonShort:
            return Entry(
                en: "Erase",
                zhHant: "清除",
                ja: "消去",
                ko: "지우기"
            )
        case .eraseQuickPresets:
            return Entry(
                en: "Quick Select",
                zhHant: "快速選取",
                ja: "クイック選択",
                ko: "빠른 선택"
            )
        case .erasePresetToday:
            return Entry(
                en: "Today",
                zhHant: "今天",
                ja: "今日",
                ko: "오늘"
            )
        case .erasePresetYesterday:
            return Entry(
                en: "Yesterday",
                zhHant: "昨天",
                ja: "昨日",
                ko: "어제"
            )
        case .erasePresetLast7Days:
            return Entry(
                en: "Last 7 Days",
                zhHant: "過去 7 天",
                ja: "過去7日間",
                ko: "최근 7일"
            )
        case .erasePresetLast30Days:
            return Entry(
                en: "Last 30 Days",
                zhHant: "過去 30 天",
                ja: "過去30日間",
                ko: "최근 30일"
            )
        case .eraseModeSingleDay:
            return Entry(
                en: "Single Day",
                zhHant: "單一日期",
                ja: "1日指定",
                ko: "하루 선택"
            )
        case .eraseModePeriod:
            return Entry(
                en: "Period",
                zhHant: "自訂區間",
                ja: "期間指定",
                ko: "기간 선택"
            )
        case .eraseSelectDay:
            return Entry(
                en: "Day",
                zhHant: "日期",
                ja: "日付",
                ko: "날짜"
            )
        case .eraseFromLabel:
            return Entry(
                en: "From",
                zhHant: "開始",
                ja: "開始",
                ko: "시작"
            )
        case .eraseToLabel:
            return Entry(
                en: "To",
                zhHant: "結束",
                ja: "終了",
                ko: "종료"
            )
        case .eraseIncludeTime:
            return Entry(
                en: "Include Time",
                zhHant: "指定時間",
                ja: "時刻も指定",
                ko: "시간 포함"
            )
        case .eraseScanningEntries:
            return Entry(
                en: "Scanning GaitFit entries…",
                zhHant: "正在掃描 GaitFit 紀錄…",
                ja: "GaitFit の記録を確認中…",
                ko: "GaitFit 기록을 확인하는 중…"
            )
        case .eraseNoEntriesFound:
            return Entry(
                en: "No GaitFit steps in this range",
                zhHant: "此區間內沒有 GaitFit 步數紀錄",
                ja: "この期間に GaitFit の歩数はありません",
                ko: "이 기간에 GaitFit 걸음 기록이 없습니다"
            )
        case .eraseScopeDisclaimer:
            return Entry(
                en:
                    "Only steps created by GaitFit will be deleted. Steps from iPhone or Apple Watch are never affected.",
                zhHant: "僅會刪除由 GaitFit 建立的步數紀錄，iPhone 或 Apple Watch 記錄的步數完全不受影響。",
                ja: "GaitFit が作成した歩数のみが削除されます。iPhone や Apple Watch の歩数には一切影響しません。",
                ko: "GaitFit에서 생성한 걸음 수만 삭제됩니다. iPhone 또는 Apple Watch의 걸음 수는 영향을 받지 않습니다."
            )
        case .eraseConfirmTitle:
            return Entry(
                en: "Erase GaitFit Steps?",
                zhHant: "確定清除步數紀錄？",
                ja: "歩数記録を消去しますか？",
                ko: "걸음 기록을 지울까요?"
            )
        case .eraseConfirmAction:
            return Entry(
                en: "Erase Permanently",
                zhHant: "永久清除",
                ja: "完全に消去",
                ko: "영구 삭제"
            )
        case .eraseInvalidRange:
            return Entry(
                en: "End time must be after start time.",
                zhHant: "結束時間必須晚於開始時間。",
                ja: "終了時刻は開始時刻より後に設定してください。",
                ko: "종료 시간은 시작 시간보다 이후여야 합니다."
            )
        }
    }
}
