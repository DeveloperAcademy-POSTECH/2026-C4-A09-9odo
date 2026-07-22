//
//  TodoView.swift
//  9odo
//

import SwiftUI
import SwiftData

struct TodoView: View {
    @Bindable var viewModel: TodoViewModel

    @FocusState private var isTodoInputFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TodoHeaderComponent(
                date: viewModel.selectedDate
            )

            MonthHeaderComponent(
                weekOfMonth: viewModel.selectedWeekOfMonth
            )

            WeekDateStripComponent(
                selectedDate: viewModel.selectedDate
            ) { date in
                viewModel.selectDate(date)
                isTodoInputFocused = false
            }
            .padding(.top, 6)

            if viewModel.isTodaySelected {
                PriorityTodoDropAreaComponent(
                    priorityTodoTitle: viewModel.priorityTodo?.title
                ) { todoIDs in
                    viewModel.selectPriorityTodo(from: todoIDs)
                }
                .padding(.top, 16)
            }

            TodoSectionHeaderComponent(
                incompleteTodoCount: viewModel.incompleteTodoCount
            ) {
                startAddingTodo()
            }
            .padding(.top, viewModel.isTodaySelected ? 24 : 32)

            if viewModel.isAddingTodo {
                TodoInputComponent(
                    title: $viewModel.newTodoTitle,
                    focus: $isTodoInputFocused,
                    onSubmit: addTodo
                )
                .padding(.top, 28)
            } else if viewModel.todoCount == 0 {
                EmptyTodoMessageComponent(
                    isFutureDateSelected: viewModel.isFutureDateSelected
                )
                .padding(.top, viewModel.isTodaySelected ? 181 : 190)
            } else {
                TodoListComponent(
                    incompleteTodos: viewModel.incompleteTodos,
                    completedTodos: viewModel.completedTodos
                )
                .padding(.top, 12)
            }

            if viewModel.isAddingTodo || viewModel.todoCount == 0 {
                Spacer()
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 40)
        .background(TodoViewColor.background)
    }

    private func startAddingTodo() {
        viewModel.startAddingTodo()

        DispatchQueue.main.async {
            isTodoInputFocused = true
        }
    }

    private func addTodo() {
        guard viewModel.submitNewTodo() else {
            return
        }

        isTodoInputFocused = false
    }
}

#Preview("Today Todos") {
    let container = try! ModelContainer(
        for: TodoItem.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    let context = ModelContext(container)
    let date = Calendar.current.date(
        from: DateComponents(year: 2026, month: 7, day: 8)
    ) ?? .now

    context.insert(
        TodoItem(
            title: "난 내일 밥을 먹을 것이야.",
            date: date,
            order: 0
        )
    )
    context.insert(
        TodoItem(
            title: "난 내일 밥을 먹을 것이야.",
            date: date,
            order: 1
        )
    )

    let completedTodo = TodoItem(
        title: "난 내일 밥을 먹을 것이야.",
        date: date,
        order: 2
    )
    completedTodo.isCompleted = true
    context.insert(completedTodo)
    try? context.save()

    let viewModel = TodoViewModel(
        modelContext: context,
        initialDate: date,
        today: date
    )

    return TodoView(viewModel: viewModel)
        .modelContainer(container)
}

#Preview("Future Empty") {
    let container = try! ModelContainer(
        for: TodoItem.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    let context = ModelContext(container)
    let today = Calendar.current.date(
        from: DateComponents(year: 2026, month: 7, day: 8)
    ) ?? .now
    let futureDate = Calendar.current.date(
        from: DateComponents(year: 2026, month: 7, day: 9)
    ) ?? .now

    let viewModel = TodoViewModel(
        modelContext: context,
        initialDate: futureDate,
        today: today
    )

    return TodoView(viewModel: viewModel)
        .modelContainer(container)
}
