//
//  TodoItem.swift
//  9odo
//

import Foundation
import SwiftData

@Model
class TodoItem {
    var id: UUID
    var title: String
    var date: Date          // 어느 날 할 일인지
    var isCompleted: Bool
    var order: Int          // 같은 날 내 정렬 순서
    var recordingFileName: String?  // 녹음 파일명 (믹싱 후 저장된 파일)

    init(title: String, date: Date, order: Int = 0) {
        self.id = UUID()
        self.title = title
        self.date = Calendar.current.startOfDay(for: date)
        self.isCompleted = false
        self.order = order
        self.recordingFileName = nil
    }
}
