//
//  OpenMissionIntent.swift
//  AlarmKitTest
//
//  Created by 김나영 on 7/10/26.
//


import AppIntents
import AlarmKit
import Foundation

struct OpenMissionIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "미션 시작하기"
    static var openAppWhenRun: Bool = true
    
    @Parameter(title: "Alarm ID")
    var alarmID: String
    
    init() {}
    
    init(alarmID: String) {
        self.alarmID = alarmID
    }
    
    func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(name: Notification.Name("ShowVoiceMission"), object: alarmID)
        return .result()
    }
}
