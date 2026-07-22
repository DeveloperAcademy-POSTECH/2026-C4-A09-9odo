//
//  TodoViewModel.swift
//  9odo
//

import Foundation
import SwiftData
import Observation

@Observable
class TodoViewModel {
    private let modelContext: ModelContext
    private let calendar = Calendar.current
    private let today: Date
    var todos: [TodoItem] = []
    var selectedDate: Date
    private(set) var priorityTodoID: UUID?
    var newTodoTitle: String = ""
    var isAddingTodo: Bool = false
    var selectedDay: Int {
        calendar.component(.day, from: selectedDate)
    }

    var selectedWeekOfMonth: Int {
        TodoWeekCalculator.weekOfMonth(
            containing: selectedDate,
            calendar: calendar
        )
    }

    var isTodaySelected: Bool {
        calendar.isDate(
            selectedDate,
            inSameDayAs: today
        )
    }

    var isFutureDateSelected: Bool {
        selectedDate > today
    }

    init(
        modelContext: ModelContext,
        initialDate: Date,
        today: Date = .now
    ) {
        self.modelContext = modelContext
        self.selectedDate = Calendar.current.startOfDay(
            for: initialDate
        )
        self.today = Calendar.current.startOfDay(
            for: today
        )

        fetchTodos()
    }

    func selectDay(_ day: Int) {
        var components = calendar.dateComponents(
            [.year, .month],
            from: selectedDate
        )
        components.day = day

        guard let newDate = calendar.date(from: components) else {
            return
        }

        selectDate(newDate)
    }

    func selectDate(_ date: Date) {
        selectedDate = calendar.startOfDay(for: date)
        priorityTodoID = nil
        isAddingTodo = false
        newTodoTitle = ""
    }

    func startAddingTodo() {
        isAddingTodo = true
    }

    @discardableResult
    func submitNewTodo() -> Bool {
        let title = newTodoTitle
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !title.isEmpty else {
            return false
        }

        addTodo(
            title: title,
            date: selectedDate
        )

        newTodoTitle = ""
        isAddingTodo = false

        return true
    }

    // MARK: - 날짜별 투두 필터링
    var todosForSelectedDate: [TodoItem] {
        todos
            .filter {
                Calendar.current.isDate(
                    $0.date,
                    inSameDayAs: selectedDate
                )
            }
            .sorted { $0.order < $1.order }
    }

    var completedTodos: [TodoItem] {
        todosForSelectedDate.filter { $0.isCompleted }
    }

    var incompleteTodos: [TodoItem] {
        todosForSelectedDate.filter { !$0.isCompleted }
    }

    var incompleteTodoCount: Int {
        incompleteTodos.count
    }

    var todoCount: Int {
        todosForSelectedDate.count
    }

    var priorityTodo: TodoItem? {
        guard let priorityTodoID else {
            return nil
        }

        return incompleteTodos.first {
            $0.id == priorityTodoID
        }
    }

    func selectPriorityTodo(from todoIDs: [String]) -> Bool {
        guard
            isTodaySelected,
            let todoIDString = todoIDs.first,
            let todoID = UUID(uuidString: todoIDString),
            incompleteTodos.contains(where: { $0.id == todoID })
        else {
            return false
        }

        priorityTodoID = todoID
        return true
    }
    // MARK: - CRUD

    /// SwiftData에서 전체 투두 목록을 불러와 todos에 저장
    func fetchTodos() {
        let descriptor = FetchDescriptor<TodoItem>(
            sortBy: [SortDescriptor(\.order)]
        )
        todos = (try? modelContext.fetch(descriptor)) ?? []
    }

    /// 새 투두 항목을 추가 (현재 선택된 날짜 기준 마지막 순서로 삽입)
    func addTodo(title: String, date: Date) {
        let nextOrder = (todosForSelectedDate.map { $0.order }.max() ?? -1) + 1
        let item = TodoItem(title: title, date: date, order: nextOrder)
        modelContext.insert(item)
        save()
    }

    /// 기존 투두의 제목을 수정
    func updateTitle(todo: TodoItem, newTitle: String) {
        todo.title = newTitle
        save()
    }

    /// 투두 항목을 삭제
    func deleteTodo(todo: TodoItem) {
        if priorityTodoID == todo.id {
            priorityTodoID = nil
        }

        modelContext.delete(todo)
        save()
    }

    /// 투두를 완료 처리하고 녹음 파일명을 연결 (알람 해제 시 호출)
    func complete(
        todo: TodoItem,
        recordingFileName: String? = nil
    ) {
        if priorityTodoID == todo.id {
            priorityTodoID = nil
        }

        todo.isCompleted = true
        todo.recordingFileName = recordingFileName
        save()
    }

    /// 드래그&드롭 후 순서를 재정렬 (order 인덱스 갱신)
    func reorder(todos: [TodoItem]) {
        for (index, todo) in todos.enumerated() {
            todo.order = index
        }
        save()
    }

    // MARK: - 내부

    /// SwiftData 저장 후 todos 배열 갱신 (모든 변경 후 공통 호출)
    private func save() {
        try? modelContext.save()
        fetchTodos()
    }
}
