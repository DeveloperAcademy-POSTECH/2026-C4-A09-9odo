//
//  TodoViewModel.swift
//  9odo
//

import Foundation
import SwiftData
import Observation

@Observable
class TodoViewModel {
    private var modelContext: ModelContext

    var todos: [TodoItem] = []
    var selectedDate: Date = Calendar.current.startOfDay(for: Date())

    // MARK: - 활성 태스크 상태
    var activeTodoID: UUID? = nil
    var alarmFireDate: Date? = nil
    var activeGroupID: UUID? = nil
    var activeSttSummary: String = ""
    var timeRemaining: TimeInterval = 0

    @ObservationIgnored private var countdownTimer: Timer? = nil

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        fetchTodos()
    }

    // MARK: - 날짜별 투두 필터링
    var todosForSelectedDate: [TodoItem] {
        todos
            .filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
            .sorted { $0.order < $1.order }
    }

    var completedTodos: [TodoItem] {
        todosForSelectedDate.filter { $0.isCompleted }
    }

    var incompleteTodos: [TodoItem] {
        todosForSelectedDate.filter { !$0.isCompleted && $0.id != activeTodoID }
    }

    /// 현재 활성 태스크 TodoItem
    var activeTodo: TodoItem? {
        guard let id = activeTodoID else { return nil }
        return todos.first { $0.id == id }
    }

    // MARK: - CRUD

    func fetchTodos() {
        let descriptor = FetchDescriptor<TodoItem>(
            sortBy: [SortDescriptor(\.order)]
        )
        todos = (try? modelContext.fetch(descriptor)) ?? []
    }

    func addTodo(title: String, date: Date) {
        let nextOrder = (todosForSelectedDate.map { $0.order }.max() ?? -1) + 1
        let item = TodoItem(title: title, date: date, order: nextOrder)
        modelContext.insert(item)
        save()
    }

    func updateTitle(todo: TodoItem, newTitle: String) {
        todo.title = newTitle
        save()
    }

    func moveDate(todo: TodoItem, to newDate: Date) {
        todo.date = Calendar.current.startOfDay(for: newDate)
        save()
    }

    func deleteTodo(todo: TodoItem) {
        modelContext.delete(todo)
        save()
    }

    func complete(todo: TodoItem, recordingFileName: String? = nil) {
        todo.isCompleted = true
        todo.recordingFileName = recordingFileName
        save()
    }

    func reorder(todos: [TodoItem]) {
        for (index, todo) in todos.enumerated() {
            todo.order = index
        }
        save()
    }

    // MARK: - 활성 태스크 관리

    /// 알람 설정 완료 후 활성 태스크 등록
    func setActiveTask(todoID: UUID, fireDate: Date, groupID: UUID, sttSummary: String = "") {
        activeTodoID = todoID
        alarmFireDate = fireDate
        activeGroupID = groupID
        activeSttSummary = sttSummary
        saveActiveTaskToDefaults()
        startCountdown()
    }

    /// UserDefaults에서 활성 태스크 복원 (앱 재시작 시)
    func loadActiveTask() {
        let defaults = UserDefaults.standard
        if let s = defaults.string(forKey: "activeTodoID"), let uuid = UUID(uuidString: s) {
            activeTodoID = uuid
        }
        let ts = defaults.double(forKey: "alarmFireDate")
        if ts > 0 { alarmFireDate = Date(timeIntervalSince1970: ts) }
        if let s = defaults.string(forKey: "activeGroupID"), let uuid = UUID(uuidString: s) {
            activeGroupID = uuid
        }
        activeSttSummary = defaults.string(forKey: "activeSttSummary") ?? ""
        if activeTodoID != nil {
            startCountdown()
        }
    }

    /// 일정 완료 버튼 — 투두를 완료 처리하고 알람 취소
    func completeActiveTask(alarmVM: AlarmViewModel) {
        guard let todo = activeTodo else { return }
        complete(todo: todo)
        if let groupID = activeGroupID {
            alarmVM.deleteAlarmGroup(groupID: groupID)
        }
        clearActiveTask()
    }

    /// 활성 태스크 초기화 (알람 울린 후 미션 완료 시에도 호출)
    func clearActiveTask() {
        activeTodoID = nil
        alarmFireDate = nil
        activeGroupID = nil
        activeSttSummary = ""
        timeRemaining = 0
        stopCountdown()
        saveActiveTaskToDefaults()
    }

    // MARK: - 카운트다운 타이머

    func startCountdown() {
        countdownTimer?.invalidate()
        guard let fireDate = alarmFireDate, fireDate > Date() else {
            timeRemaining = 0
            return
        }
        timeRemaining = fireDate.timeIntervalSince(Date())

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            let remaining = (self.alarmFireDate ?? Date()).timeIntervalSince(Date())
            if remaining <= 0 {
                self.timeRemaining = 0
                self.countdownTimer?.invalidate()
                self.countdownTimer = nil
            } else {
                self.timeRemaining = remaining
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        countdownTimer = timer
    }

    func stopCountdown() {
        countdownTimer?.invalidate()
        countdownTimer = nil
    }

    // MARK: - 내부

    private func save() {
        try? modelContext.save()
        fetchTodos()
    }

    private func saveActiveTaskToDefaults() {
        let defaults = UserDefaults.standard
        defaults.set(activeTodoID?.uuidString, forKey: "activeTodoID")
        defaults.set(alarmFireDate?.timeIntervalSince1970 ?? 0, forKey: "alarmFireDate")
        defaults.set(activeGroupID?.uuidString, forKey: "activeGroupID")
        defaults.set(activeSttSummary, forKey: "activeSttSummary")
    }
}
