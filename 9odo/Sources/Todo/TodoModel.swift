//
//  TodoModel.swift
//  TodoTest
//
//  Created by Day Chae on 7/8/26.
//

import Foundation

struct TodoModel: Identifiable, Equatable {
    let id: UUID
    var title: String
    var isCompleted: Bool
    var isRecorded: Bool
    var isRecording: Bool
    var recordingDuration: TimeInterval
    var recordingURL: URL?

    init(
        id: UUID = UUID(),
        title: String,
        isCompleted: Bool = false,
        isRecorded: Bool = false,
        isRecording: Bool = false,
        recordingDuration: TimeInterval = 0,
        recordingURL: URL? = nil
    ) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.isRecorded = isRecorded
        self.isRecording = isRecording
        self.recordingDuration = recordingDuration
        self.recordingURL = recordingURL
    }
}
