//
//  TodoViewModel.swift
//  TodoTest
//
//  Created by Day Chae on 7/9/26.
//

import AVFoundation
import Foundation
import Observation

@MainActor
@Observable
final class TodoViewModel {
    var todos: [TodoModel]
    var recordingErrorMessage: String?

    private var audioRecorder: AVAudioRecorder?
    private var audioPlayer: AVAudioPlayer?
    private var recordingTodoID: TodoModel.ID?
    private var recordingTimerTask: Task<Void, Never>?

    init(todos: [TodoModel]? = nil) {
        self.todos = todos ?? Self.sampleTodos
    }

    func addTodo() {
        todos.append(
            TodoModel(
                title: "",
                isRecorded: false
            )
        )
    }

    func toggleTodo(id: TodoModel.ID) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].isCompleted.toggle()
    }

    func updateTodoTitle(id: TodoModel.ID, title: String) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].title = title
    }

    func performAction(id: TodoModel.ID) {
        guard let todo = todos.first(where: { $0.id == id }) else { return }

        if todo.isRecorded {
            playTodo(for: todo)
        } else {
            Task {
                await startRecording(id: id)
            }
        }
    }

    func finishRecording(id: TodoModel.ID) {
        guard recordingTodoID == id else { return }
        let duration = audioRecorder?.currentTime ?? 0
        stopActiveRecording()

        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].isRecording = false
        todos[index].recordingDuration = duration
        todos[index].isRecorded = duration > 0
    }

    func cancelRecording(id: TodoModel.ID) {
        guard recordingTodoID == id else { return }
        let url = audioRecorder?.url
        stopActiveRecording()

        if let url {
            try? FileManager.default.removeItem(at: url)
        }

        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].isRecording = false
        todos[index].isRecorded = false
        todos[index].recordingDuration = 0
        todos[index].recordingURL = nil
    }

    private func startRecording(id: TodoModel.ID) async {
        if let recordingTodoID {
            finishRecording(id: recordingTodoID)
        }

        guard await requestRecordPermission() else {
            recordingErrorMessage = "마이크 권한이 필요합니다. 설정에서 권한을 허용해 주세요."
            return
        }

        do {
            let url = recordingFileURL(for: id)
            try configureAudioSession()

            let recorder = try AVAudioRecorder(url: url, settings: recordingSettings)
            recorder.isMeteringEnabled = true
            recorder.prepareToRecord()
            recorder.record()

            audioRecorder = recorder
            recordingTodoID = id

            guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
            todos[index].isRecording = true
            todos[index].isRecorded = false
            todos[index].recordingDuration = 0
            todos[index].recordingURL = url

            startRecordingTimer()
        } catch {
            recordingErrorMessage = "녹음을 시작할 수 없습니다."
        }
    }

    private func playTodo(for todo: TodoModel) {
        guard let url = todo.recordingURL else { return }

        do {
            try configureAudioSession()
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.prepareToPlay()
            audioPlayer?.play()
        } catch {
            recordingErrorMessage = "녹음 파일을 재생할 수 없습니다."
        }
    }

    private func requestRecordPermission() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }

    private func configureAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP])
        try session.setActive(true)
    }

    private func stopActiveRecording() {
        recordingTimerTask?.cancel()
        recordingTimerTask = nil
        audioRecorder?.stop()
        audioRecorder = nil
        recordingTodoID = nil
    }

    private func startRecordingTimer() {
        recordingTimerTask?.cancel()
        recordingTimerTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                self?.updateRecordingDuration()
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }
    }

    private func updateRecordingDuration() {
        guard
            let recordingTodoID,
            let recorder = audioRecorder,
            let index = todos.firstIndex(where: { $0.id == recordingTodoID })
        else {
            return
        }

        todos[index].recordingDuration = recorder.currentTime
    }

    private func recordingFileURL(for id: TodoModel.ID) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("todo-recording-\(id.uuidString).m4a")
    }

    private var recordingSettings: [String: Any] {
        [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
    }

    private static let sampleTodos = [
        TodoModel(title: "난 내일 밥을 먹을 것이야.", isCompleted: false, isRecorded: false),
        TodoModel(title: "난 내일 밥을 먹을 것이야.", isCompleted: false, isRecorded: false),
        TodoModel(title: "난 내일 밥을 먹을 것이야.", isCompleted: true, isRecorded: false),
        TodoModel(title: "난 내일 밥을 먹을 것이야.", isCompleted: true, isRecorded: true)
    ]
}
