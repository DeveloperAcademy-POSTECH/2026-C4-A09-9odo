//
//  TodoView.swift
//  9odo
//

import SwiftUI
import SwiftData

struct TodoView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: TodoViewModel?
    @State private var newTodoTitle = ""
    @State private var isAddingTodo = false
    @State private var priorityTodoID: UUID?
    @State private var isPriorityDropTargeted = false
    @FocusState private var isTodoInputFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            monthHeader
                .padding(.top, 2)

            weekDateStrip
                .padding(.top, 6)

            priorityDropArea
                .padding(.top, 16)

            todoSectionHeader
                .padding(.top, 24)

            if isAddingTodo {
                addTodoInput
                    .padding(.top, 28)
            } else if incompleteTodoCount == 0 {
                emptyTodoMessage
                    .padding(.top, 181)
            } else {
                todoList
                    .padding(.top, 12)
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 40)
        .background(TodoViewColor.background)
        .onAppear {
            if viewModel == nil {
                viewModel = TodoViewModel(modelContext: modelContext)
            }
        }
    }

    private var incompleteTodoCount: Int {
        viewModel?.incompleteTodos.count ?? 0
    }

    private var priorityDropAreaTitle: String {
        guard
            let priorityTodoID,
            let todo = viewModel?.incompleteTodos.first(where: { $0.id == priorityTodoID })
        else {
            return "먼저 시작할 일을 드래그해 주세요."
        }

        return todo.title
    }

    private var hasPriorityTodo: Bool {
        priorityTodoID != nil
    }

    private var header: some View {
        HStack(alignment: .top) {
            Text("Wed")
                .font(.system(size: 56, weight: .bold))
                .tracking(0.4)
                .foregroundStyle(TodoViewColor.primaryText)
                .lineLimit(1)
                .frame(height: 67, alignment: .center)

            Spacer()

            VStack(alignment: .trailing, spacing: 0) {
                Text("2026")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(TodoViewColor.secondaryText)
                    .lineLimit(1)
                    .frame(height: 28, alignment: .center)

                Text("7월")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(TodoViewColor.lightText)
                    .lineLimit(1)
                    .frame(height: 28, alignment: .center)
            }
        }
    }

    private var monthHeader: some View {
        HStack(alignment: .center) {
            Text("2주차")
                .font(.system(size: 17, weight: .bold))
                .tracking(-0.43)
                .foregroundStyle(TodoViewColor.primaryText)
                .lineLimit(1)
                .frame(height: 22, alignment: .center)

            Spacer()

            Button {
            } label: {
                Image(systemName: "calendar")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(TodoViewColor.actionBlue)
                    .frame(width: 68, height: 38)
                    .glassEffect(.regular.interactive(), in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .frame(minHeight: 44)
            .accessibilityLabel("날짜 선택")
            .accessibilityHint("캘린더를 열어 날짜를 선택합니다")
        }
        .frame(height: 44)
    }

    private var weekDateStrip: some View {
        HStack(spacing: 0) {
            dateCell(day: "6", weekday: "월", isSelected: false, isSunday: false)
            dateCell(day: "7", weekday: "화", isSelected: false, isSunday: false)
            dateCell(day: "8", weekday: "수", isSelected: true, isSunday: false)
            dateCell(day: "9", weekday: "목", isSelected: false, isSunday: false)
            dateCell(day: "10", weekday: "금", isSelected: false, isSunday: false)
            dateCell(day: "12", weekday: "토", isSelected: false, isSunday: false)
            dateCell(day: "13", weekday: "일", isSelected: false, isSunday: true)
        }
        .frame(height: 96)
    }

    private func dateCell(day: String, weekday: String, isSelected: Bool, isSunday: Bool) -> some View {
        VStack(spacing: 10) {
            Text(day)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(dateNumberColor(isSelected: isSelected, isSunday: isSunday))
                .frame(height: 34)

            Text(weekday)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(dateNumberColor(isSelected: isSelected, isSunday: isSunday))
                .frame(height: 22)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 96)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? TodoViewColor.selectedDateBackground : TodoViewColor.background)
        )
    }

    private var priorityDropArea: some View {
        Text(priorityDropAreaTitle)
            .font(.system(size: 17, weight: .semibold))
            .tracking(-0.43)
            .foregroundStyle(hasPriorityTodo ? TodoViewColor.primaryText : TodoViewColor.placeholderText)
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(TodoViewColor.actionBlue.opacity(isPriorityDropTargeted ? 0.08 : 0.02))
                    .shadow(color: TodoViewColor.actionBlue.opacity(0.25), radius: 16, x: 0, y: 0)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .stroke(TodoViewColor.actionBlue, lineWidth: isPriorityDropTargeted ? 4 : 3)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .stroke(TodoViewColor.actionBlue.opacity(0.25), lineWidth: 16)
                    .blur(radius: 8)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 109)
            .dropDestination(for: String.self) { todoIDs, _ in
                handlePriorityDrop(todoIDs)
            } isTargeted: { isTargeted in
                isPriorityDropTargeted = isTargeted
            }
    }

    private var todoSectionHeader: some View {
        HStack(alignment: .center, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("할 일")
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(TodoViewColor.primaryText)
                    .lineLimit(1)
                    .frame(height: 25, alignment: .center)

                Text("\(incompleteTodoCount)")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(TodoViewColor.actionBlue)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                startAddingTodo()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 28, weight: .regular))
                    .foregroundStyle(TodoViewColor.actionBlue)
                    .frame(width: 68, height: 38)
                    .glassEffect(.regular.interactive(), in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .frame(minHeight: 44)
            .accessibilityLabel("할 일 추가")
            .accessibilityHint("새 할 일을 추가합니다")
        }
        .frame(height: 44)
    }

    private var todoList: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(viewModel?.incompleteTodos ?? []) { todo in
                todoRow(todo)
            }
        }
    }

    private func todoRow(_ todo: TodoItem) -> some View {
        Text(todo.title)
            .font(.system(size: 16, weight: .regular))
            .tracking(-0.31)
            .foregroundStyle(TodoViewColor.primaryText)
            .lineSpacing(5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
            .draggable(todo.id.uuidString) {
                Text(todo.title)
                    .font(.system(size: 16, weight: .regular))
                    .tracking(-0.31)
                    .foregroundStyle(TodoViewColor.primaryText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(TodoViewColor.background)
                    )
            }
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(TodoViewColor.separator)
                    .frame(height: 1)
            }
    }

    private var addTodoInput: some View {
        TextField("", text: $newTodoTitle)
            .font(.system(size: 22, weight: .regular))
            .foregroundStyle(TodoViewColor.primaryText)
            .submitLabel(.done)
            .focused($isTodoInputFocused)
            .onSubmit(addTodo)
            .padding(.bottom, 12)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(TodoViewColor.actionBlue)
                    .frame(height: 3)
            }
    }

    private var emptyTodoMessage: some View {
        Text("오늘의 할 일을 추가해 보세요.")
            .font(.system(size: 17, weight: .semibold))
            .tracking(-0.43)
            .foregroundStyle(TodoViewColor.placeholderText)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .frame(height: 22, alignment: .center)
    }

    private func startAddingTodo() {
        isAddingTodo = true
        DispatchQueue.main.async {
            isTodoInputFocused = true
        }
    }

    private func addTodo() {
        let title = newTodoTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }

        viewModel?.addTodo(title: title, date: viewModel?.selectedDate ?? Date())
        newTodoTitle = ""
        isAddingTodo = false
        isTodoInputFocused = false
    }

    private func handlePriorityDrop(_ todoIDs: [String]) -> Bool {
        guard
            let todoIDString = todoIDs.first,
            let todoID = UUID(uuidString: todoIDString),
            viewModel?.incompleteTodos.contains(where: { $0.id == todoID }) == true
        else {
            return false
        }

        priorityTodoID = todoID
        return true
    }

    private func dateNumberColor(isSelected: Bool, isSunday: Bool) -> Color {
        if isSelected {
            return TodoViewColor.primaryText
        }

        if isSunday {
            return TodoViewColor.sunday
        }

        return TodoViewColor.lightText
    }
}

private enum TodoViewColor {
    static let primaryText = Color(red: 0.004, green: 0.051, blue: 0.129)
    static let secondaryText = Color(red: 0.29, green: 0.33, blue: 0.39)
    static let lightText = Color(red: 0.72, green: 0.73, blue: 0.75)
    static let placeholderText = Color(red: 0.72, green: 0.72, blue: 0.72)
    static let actionBlue = Color(red: 0.047, green: 0.443, blue: 1.0)
    static let separator = Color(red: 0.91, green: 0.91, blue: 0.91)
    static let sunday = Color(red: 1.0, green: 0.42, blue: 0.45)
    static let selectedDateBackground = Color(red: 0.949, green: 0.965, blue: 0.984)
    static let background = Color.white
}

#Preview {
    let container = try! ModelContainer(
        for: TodoItem.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    let context = ModelContext(container)
    context.insert(TodoItem(title: "난 내일 밥을 먹을 것이야.", date: Date(), order: 0))
    context.insert(TodoItem(title: "난 내일 밥을 먹을 것이야.", date: Date(), order: 1))
    context.insert(TodoItem(title: "난 내일 밥을 먹을 것이야.", date: Date(), order: 2))
    try? context.save()

    return TodoView()
        .modelContainer(container)
}
