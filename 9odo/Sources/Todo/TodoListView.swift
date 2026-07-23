//
//  TodoListView.swift
//  9odo
//

import SwiftUI
import SwiftData
import Combine

// MARK: - 브랜드 컬러

extension Color {
    static let brand = Color(red: 0x23 / 255.0, green: 0x7C / 255.0, blue: 0xF4 / 255.0)
}

// MARK: - 환경(Environment) 접근용 컨테이너

struct TodoListContainerView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        TodoListView(modelContext: modelContext)
    }
}

// MARK: - 메인 뷰

struct TodoListView: View {
    @State private var todoVM: TodoViewModel
    @State private var alarmVM = AlarmViewModel()

    @State private var newTodoText = ""
    @State private var isAddingTodo = false
    @State private var selectedTodoForAlarm: TodoItem? = nil

    @State private var showNextTodoPicker = false
    @State private var pendingNextTodo: TodoItem? = nil
    @State private var excludedTodoIDFromPicker: UUID? = nil
    @State private var showReschedule = false
    @State private var switchingFromGroupID: UUID? = nil
    @State private var showAllDoneMessage = false
    @State private var showingCompleted = false
    @State private var editingTodo: TodoItem? = nil
    @State private var editingText: String = ""
    @FocusState private var isFocused: Bool
    @State private var isDragTargeted = false

    init(modelContext: ModelContext) {
        _todoVM = State(initialValue: TodoViewModel(modelContext: modelContext))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                // 주간 캘린더 (날짜 선택 + 알람 요일 통합)
                WeekCalendarView(
                    selectedDate: $todoVM.selectedDate,
                    completedDates: completedDates,
                    onDropTodo: { uuid, newDate in
                        if let todo = todoVM.todos.first(where: { $0.id == uuid }) {
                            todoVM.moveDate(todo: todo, to: newDate)
                        }
                    }
                )
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color(.systemBackground))

                Divider()

                // 지금 할 일 — 오늘/미래 날짜 분기
                let isToday = Calendar.current.isDateInToday(todoVM.selectedDate)
                let isPast  = todoVM.selectedDate < Calendar.current.startOfDay(for: Date())

                VStack(alignment: .leading, spacing: 8) {
                    Text("지금 할 일")
                        .font(.headline)
                        .fontWeight(.bold)
                        .padding(.horizontal, 16)

                    if isPast {
                        // 지난 날: 아무것도 표시 안 함 (드롭존/카드 숨김)
                        EmptyView()
                    } else if isToday {
                        // 오늘: 기존 활성 카드 / 드롭존
                        if let activeTodo = todoVM.activeTodo {
                            ActiveTaskCard(
                                todo: activeTodo,
                                alarmFireDate: todoVM.alarmFireDate,
                                sttSummary: todoVM.activeSttSummary,
                                canSwitch: todoVM.incompleteTodos.count > 1,
                                onComplete: {
                                    todoVM.completeActiveTask(alarmVM: alarmVM)
                                    if todoVM.incompleteTodos.isEmpty {
                                        showAllDoneMessage = true
                                    } else {
                                        showNextTodoPicker = true
                                    }
                                },
                                onSwitch: {
                                    excludedTodoIDFromPicker = todoVM.activeTodoID
                                    switchingFromGroupID = todoVM.activeGroupID
                                    // 알람은 아직 삭제하지 않음 — 새 알람 설정 성공 시에만 삭제
                                    showNextTodoPicker = true
                                }
                            )
                            .padding(.horizontal, 16)
                        } else {
                            AlarmDropZone(isTargeted: isDragTargeted)
                                .padding(.horizontal, 16)
                                .dropDestination(for: String.self) { items, _ in
                                    guard let idString = items.first,
                                          let uuid = UUID(uuidString: idString),
                                          let todo = todoVM.todos.first(where: { $0.id == uuid })
                                    else { return false }
                                    selectedTodoForAlarm = todo
                                    return true
                                } isTargeted: { targeted in
                                    isDragTargeted = targeted
                                }
                        }
                    } else {
                        // 미래 날짜: 알람 설정 프롬프트
                        FutureAlarmPrompt(hasTodos: !todoVM.incompleteTodos.isEmpty) {
                            if !todoVM.incompleteTodos.isEmpty {
                                showNextTodoPicker = true
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 4)

                // 할 일 / 완료 탭 + 추가 버튼 (같은 행)
                HStack(alignment: .center) {
                    HStack(spacing: 16) {
                        Button(action: { withAnimation(.easeInOut(duration: 0.2)) { showingCompleted = false } }) {
                            HStack(spacing: 4) {
                                Text("할 일")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(showingCompleted ? .secondary : .primary)
                                Text("\(todoVM.incompleteTodos.count)")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(showingCompleted ? .secondary : .brand)
                            }
                        }
                        .buttonStyle(.plain)

                        Button(action: { withAnimation(.easeInOut(duration: 0.2)) { showingCompleted = true } }) {
                            HStack(spacing: 4) {
                                Text("완료")
                                    .font(.subheadline)
                                    .fontWeight(showingCompleted ? .bold : .regular)
                                    .foregroundColor(showingCompleted ? .primary : .secondary)
                                Text("\(todoVM.completedTodos.count)")
                                    .font(.subheadline)
                                    .fontWeight(showingCompleted ? .bold : .regular)
                                    .foregroundColor(showingCompleted ? .primary : .secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    // + 버튼 — 통계 행 오른쪽 인라인
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            if isAddingTodo {
                                isAddingTodo = false
                                newTodoText = ""
                                isFocused = false
                            } else {
                                isAddingTodo = true
                                isFocused = true
                            }
                        }
                    }) {
                        Image(systemName: isAddingTodo ? "xmark" : "plus")
                            .font(.title3)
                            .fontWeight(.medium)
                            .foregroundColor(.brand)
                            .frame(width: 52, height: 52)
                            .background(Color(.systemBackground))
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.10), radius: 6, x: 0, y: 3)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 8)

                // 할 일 입력 카드 (통계 행 바로 아래)
                if isAddingTodo {
                    TextField("할 일을 입력하세요", text: $newTodoText)
                        .font(.body)
                        .onSubmit { addTodo() }
                        .focused($isFocused)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 18)
                        .background(Color(.systemBackground))
                        .cornerRadius(16)
                        .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                // 투두 목록 (각 아이템 개별 카드)
                List {
                    if !todoVM.incompleteTodos.isEmpty {
                        Text("해야 할 일")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(showingCompleted ? .secondary : .primary)
                            .listRowBackground(Color(.systemGroupedBackground))
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 2, trailing: 20))

                        ForEach(todoVM.incompleteTodos) { todo in
                            TodoRow(todo: todo, dimmed: showingCompleted)
                                .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 14))
                                .listRowBackground(Color(.systemGroupedBackground))
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                                .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                    Button {
                                        editingTodo = todo
                                        editingText = todo.title
                                    } label: {
                                        Image(systemName: "pencil")
                                    }
                                    .tint(.yellow)
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        todoVM.deleteTodo(todo: todo)
                                    } label: {
                                        Label("삭제", systemImage: "trash")
                                    }
                                }
                        }
                    }

                    if !todoVM.completedTodos.isEmpty {
                        Text("완료한 일")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(showingCompleted ? .primary : .secondary)
                            .listRowBackground(Color(.systemGroupedBackground))
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 2, trailing: 20))

                        ForEach(todoVM.completedTodos) { todo in
                            Text(todo.title)
                                .strikethrough(color: showingCompleted ? .primary : .secondary)
                                .foregroundColor(showingCompleted ? .primary : .secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                                .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 14))
                                .listRowBackground(Color(.systemGroupedBackground))
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        todoVM.deleteTodo(todo: todo)
                                    } label: {
                                        Label("삭제", systemImage: "trash")
                                    }
                                }
                        }
                    }

                    // 빈 상태 안내
                    if todoVM.incompleteTodos.isEmpty && todoVM.completedTodos.isEmpty {
                        Text("오늘의 할 일을 추가해 보세요.")
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 40)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(Color(.systemGroupedBackground))
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                EmptyView()
            }
            .navigationDestination(item: $selectedTodoForAlarm) { todo in
                AlarmSettingView(
                    alarmVM: alarmVM,
                    selectedTodo: todo,
                    onAlarmSet: { fireDate, groupID in
                        // 교체인 경우 — 이제 새 알람이 확정됐으므로 이전 알람 삭제
                        if let oldGroupID = switchingFromGroupID {
                            alarmVM.deleteAlarmGroup(groupID: oldGroupID)
                            todoVM.clearActiveTask()
                            switchingFromGroupID = nil
                        }
                        todoVM.setActiveTask(
                            todoID: todo.id,
                            fireDate: fireDate,
                            groupID: groupID,
                            sttSummary: alarmVM.audioManager.sttSummary
                        )
                    }
                )
            }
        }
        .sheet(isPresented: $showNextTodoPicker, onDismiss: {
            if let pending = pendingNextTodo {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    selectedTodoForAlarm = pending
                    pendingNextTodo = nil
                }
            } else {
                // 선택 없이 닫힘 — 교체 중이었다면 상태 원상복구
                switchingFromGroupID = nil
                excludedTodoIDFromPicker = nil
            }
        }) {
            NextTodoPickerView(
                todos: todoVM.incompleteTodos.filter { $0.id != excludedTodoIDFromPicker }
            ) { selected in
                pendingNextTodo = selected
                excludedTodoIDFromPicker = nil
                showNextTodoPicker = false
            }
        }
        .alert("할 일 수정", isPresented: Binding(
            get: { editingTodo != nil },
            set: { if !$0 { editingTodo = nil } }
        )) {
            TextField("할 일", text: $editingText)
            Button("저장") {
                if let todo = editingTodo {
                    let trimmed = editingText.trimmingCharacters(in: .whitespaces)
                    if !trimmed.isEmpty {
                        todoVM.updateTitle(todo: todo, newTitle: trimmed)
                    }
                }
                editingTodo = nil
            }
            Button("취소", role: .cancel) { editingTodo = nil }
        }
        .alert("오늘 하루도 고생하셨어요! 🎉", isPresented: $showAllDoneMessage) {
            Button("확인") {}
        } message: {
            Text("오늘의 모든 할 일을 완료했어요.")
        }
        .onAppear {
            Task { await alarmVM.requestAuthorization() }
            alarmVM.fetchAlarms()
            todoVM.loadActiveTask()
        }
        // LLM 요약이 나중에 완료돼도 카드에 반영
        .onChange(of: alarmVM.audioManager.sttSummary) { _, newSummary in
            guard todoVM.activeTodoID != nil, !newSummary.isEmpty else { return }
            todoVM.activeSttSummary = newSummary
            UserDefaults.standard.set(newSummary, forKey: "activeSttSummary")
        }
        // 선택 날짜가 바뀌면 알람 요일도 동기화
        .onChange(of: todoVM.selectedDate) { _, newDate in
            let cal = Calendar.current
            let weekdayValue = cal.component(.weekday, from: newDate)
            if let weekday = AlarmWeekday(rawValue: weekdayValue),
               weekday != alarmVM.selectedWeekday {
                alarmVM.selectedWeekday = weekday
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: Notification.Name("ShowVoiceMission"))
                .receive(on: RunLoop.main)
        ) { notification in
            alarmVM.handleMissionIntent(notification: notification)
        }
        // fullScreenCover가 완전히 닫힌 뒤(onDismiss) 시트를 띄워야 충돌 없음
        .fullScreenCover(isPresented: $alarmVM.showVoiceMission, onDismiss: {
            if todoVM.activeTodo != nil {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    showReschedule = true
                }
            }
        }) {
            VoiceMissionView(alarmID: alarmVM.activeAlarmID) {
                alarmVM.fetchAlarms()
            }
        }
        .sheet(isPresented: $showReschedule) {
            let capturedGroupID = todoVM.activeGroupID
            let capturedTodoID = todoVM.activeTodoID
            let capturedTitle = todoVM.activeTodo?.title ?? "할 일"
            RescheduleAlarmView(
                todoTitle: capturedTitle,
                onReschedule: { newDate in
                    guard let groupID = capturedGroupID,
                          let todoID = capturedTodoID else {
                        print("reschedule guard 실패: groupID=\(String(describing: capturedGroupID)), todoID=\(String(describing: capturedTodoID))")
                        return false
                    }
                    return await alarmVM.rescheduleAlarm(groupID: groupID, newFireDate: newDate) { newGroupID, newFireDate in
                        todoVM.setActiveTask(todoID: todoID, fireDate: newFireDate, groupID: newGroupID)
                    }
                },
                onSkip: {
                    // 포기: AlarmGroupStore 정리 후 활성 태스크 해제
                    if let groupID = capturedGroupID {
                        alarmVM.deleteAlarmGroup(groupID: groupID)
                    }
                    todoVM.clearActiveTask()
                }
            )
        }
    }

    private var completedDates: Set<Date> {
        Set(todoVM.todos.filter { $0.isCompleted }.map { Calendar.current.startOfDay(for: $0.date) })
    }

    private func addTodo() {
        let trimmed = newTodoText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        todoVM.addTodo(title: trimmed, date: todoVM.selectedDate)
        newTodoText = ""
        isFocused = false
        withAnimation { isAddingTodo = false }
    }
}

// MARK: - 주간 캘린더

struct WeekCalendarView: View {
    @Binding var selectedDate: Date
    var completedDates: Set<Date> = []
    var onDropTodo: ((UUID, Date) -> Void)? = nil

    @State private var weekStart: Date
    @State private var isExpanded: Bool = false
    @State private var displayMonth: Date
    @State private var targetedDate: Date? = nil

    private let cal = Calendar.current
    private let dayLabels = ["일", "월", "화", "수", "목", "금", "토"]

    init(selectedDate: Binding<Date>, completedDates: Set<Date> = [], onDropTodo: ((UUID, Date) -> Void)? = nil) {
        self._selectedDate = selectedDate
        self.completedDates = completedDates
        self.onDropTodo = onDropTodo
        let ws = Self.startOfWeek(for: selectedDate.wrappedValue)
        self._weekStart = State(initialValue: ws)
        self._displayMonth = State(initialValue: Calendar.current.startOfDay(for: selectedDate.wrappedValue))
    }

    var body: some View {
        VStack(spacing: 10) {

            // 헤더: 연/월/주차 + 오늘 버튼 + 이동 버튼
            HStack(spacing: 6) {
                Text(headerLabel)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)

                Spacer()

                // 오늘 버튼 (liquid glass)
                Button(action: goToToday) {
                    Text("오늘")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .glassEffect(in: Capsule())
                }

                // 이전 버튼 (liquid glass)
                Button(action: { movePeriod(-1) }) {
                    Image(systemName: "chevron.left")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.primary)
                        .frame(width: 30, height: 30)
                        .glassEffect(in: Circle())
                }

                // 다음 버튼 (liquid glass)
                Button(action: { movePeriod(1) }) {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.primary)
                        .frame(width: 30, height: 30)
                        .glassEffect(in: Circle())
                }
            }

            if isExpanded {
                // 월간 전체 그리드
                MonthGridView(
                    displayMonth: $displayMonth,
                    selectedDate: $selectedDate,
                    completedDates: completedDates,
                    onDropTodo: onDropTodo
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            } else {
                // 주간 날짜 행
                HStack(spacing: 0) {
                    ForEach(Array(weekDates.enumerated()), id: \.offset) { idx, date in
                        let isSelected = cal.isDate(date, inSameDayAs: selectedDate)
                        let isToday = cal.isDateInToday(date)
                        let dayNumber = cal.component(.day, from: date)
                        let hasCompleted = completedDates.contains(cal.startOfDay(for: date))
                        let isPast = cal.startOfDay(for: date) < cal.startOfDay(for: Date())
                        let isDropTargeted = targetedDate.map { cal.isDate($0, inSameDayAs: date) } ?? false

                        Button(action: { selectedDate = date }) {
                            VStack(spacing: 3) {
                                // 완료 표시 점
                                Circle()
                                    .fill(hasCompleted ? Color.brand : Color.clear)
                                    .frame(width: 5, height: 5)

                                // 요일 라벨
                                Text(dayLabels[idx])
                                    .font(.caption2)
                                    .foregroundColor(
                                        isPast ? Color(.tertiaryLabel) :
                                        (isSelected ? .brand : .secondary)
                                    )

                                // 날짜 원형
                                ZStack {
                                    Circle()
                                        .fill(
                                            isSelected ? Color.brand :
                                            (isDropTargeted ? Color.brand.opacity(0.15) : Color.clear)
                                        )
                                        .frame(width: 40, height: 40)

                                    if isDropTargeted && !isSelected {
                                        Circle()
                                            .strokeBorder(Color.brand, lineWidth: 2)
                                            .frame(width: 40, height: 40)
                                    } else if isToday && !isSelected {
                                        Circle()
                                            .strokeBorder(Color.brand, lineWidth: 1.5)
                                            .frame(width: 40, height: 40)
                                    }

                                    Text("\(dayNumber)")
                                        .font(.title3)
                                        .fontWeight(isSelected || isToday ? .bold : .medium)
                                        .foregroundColor(
                                            isSelected ? .white :
                                            (isPast ? Color(.tertiaryLabel) :
                                            (isToday ? .brand : .primary))
                                        )
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .frame(maxWidth: .infinity)
                        .dropDestination(for: String.self) { items, _ in
                            guard !isPast,
                                  let idString = items.first,
                                  let uuid = UUID(uuidString: idString)
                            else { return false }
                            onDropTodo?(uuid, date)
                            return true
                        } isTargeted: { targeting in
                            targetedDate = (targeting && !isPast) ? date : nil
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            // 펼치기 / 접기 화살표
            Button(action: {
                withAnimation(.easeInOut(duration: 0.25)) {
                    isExpanded.toggle()
                    if isExpanded {
                        displayMonth = cal.startOfDay(for: weekStart)
                    }
                }
            }) {
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 2)
            }
            .buttonStyle(.plain)
        }
        .gesture(
            DragGesture(minimumDistance: 40, coordinateSpace: .local)
                .onEnded { value in
                    let horizontal = value.translation.width
                    let vertical = abs(value.translation.height)
                    // 가로 스와이프가 세로보다 클 때만 처리
                    guard abs(horizontal) > vertical else { return }
                    withAnimation(.easeInOut(duration: 0.2)) {
                        movePeriod(horizontal < 0 ? 1 : -1)
                    }
                }
        )
        .onChange(of: selectedDate) { _, newDate in
            let weekEnd = cal.date(byAdding: .day, value: 6, to: weekStart)!
            if newDate < weekStart || newDate > weekEnd {
                weekStart = Self.startOfWeek(for: newDate)
            }
            // 펼쳐진 상태에서 날짜 선택 시 해당 월로 이동
            if isExpanded {
                displayMonth = cal.startOfDay(for: newDate)
            }
        }
    }

    // MARK: - Helpers

    private var headerLabel: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "yyyy년 M월"
        let baseDate = isExpanded ? displayMonth : weekStart
        let monthStr = formatter.string(from: baseDate)
        if isExpanded {
            return monthStr
        }
        // 주간 모드: N주차 표시
        let midWeek = cal.date(byAdding: .day, value: 3, to: weekStart) ?? weekStart
        let weekNum = cal.component(.weekOfMonth, from: midWeek)
        return "\(monthStr) \(weekNum)주차"
    }

    private var weekDates: [Date] {
        (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: weekStart) }
    }

    private func goToToday() {
        let today = cal.startOfDay(for: Date())
        selectedDate = today
        weekStart = Self.startOfWeek(for: today)
        displayMonth = today
        withAnimation(.easeInOut(duration: 0.25)) { isExpanded = false }
    }

    private func movePeriod(_ delta: Int) {
        if isExpanded {
            displayMonth = cal.date(byAdding: .month, value: delta, to: displayMonth) ?? displayMonth
        } else {
            weekStart = cal.date(byAdding: .weekOfYear, value: delta, to: weekStart) ?? weekStart
        }
    }

    private static func startOfWeek(for date: Date) -> Date {
        let cal = Calendar.current
        var comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        comps.weekday = 1 // 일요일 시작
        return cal.startOfDay(for: cal.date(from: comps) ?? date)
    }
}

// MARK: - 월간 캘린더 그리드

struct MonthGridView: View {
    @Binding var displayMonth: Date
    @Binding var selectedDate: Date
    var completedDates: Set<Date>
    var onDropTodo: ((UUID, Date) -> Void)? = nil

    @State private var targetedDate: Date? = nil
    private let cal = Calendar.current
    private let dayLabels = ["일", "월", "화", "수", "목", "금", "토"]

    var body: some View {
        VStack(spacing: 6) {
            // 요일 헤더
            HStack(spacing: 0) {
                ForEach(dayLabels, id: \.self) { label in
                    Text(label)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            // 날짜 격자
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 4) {
                ForEach(Array(monthDates.enumerated()), id: \.offset) { _, date in
                    if let date = date {
                        let isSelected = cal.isDate(date, inSameDayAs: selectedDate)
                        let isToday = cal.isDateInToday(date)
                        let isCurrentMonth = cal.isDate(date, equalTo: displayMonth, toGranularity: .month)
                        let dayNumber = cal.component(.day, from: date)
                        let hasCompleted = completedDates.contains(cal.startOfDay(for: date))
                        let isPast = date < cal.startOfDay(for: Date()) && !isToday
                        let isTargeted = targetedDate.map { cal.isDate($0, inSameDayAs: date) } ?? false

                        Button(action: { selectedDate = date }) {
                            VStack(spacing: 2) {
                                // 완료 표시 점
                                Circle()
                                    .fill(hasCompleted ? Color.brand : Color.clear)
                                    .frame(width: 4, height: 4)

                                ZStack {
                                    Circle()
                                        .fill(
                                            isTargeted ? Color.brand.opacity(0.2) :
                                            (isSelected ? Color.brand : Color.clear)
                                        )
                                        .frame(width: 34, height: 34)

                                    if isToday && !isSelected {
                                        Circle()
                                            .strokeBorder(Color.brand, lineWidth: 1.5)
                                            .frame(width: 34, height: 34)
                                    }

                                    Text("\(dayNumber)")
                                        .font(.callout)
                                        .fontWeight(isSelected || isToday ? .bold : .regular)
                                        .foregroundColor(
                                            isSelected ? .white :
                                            (isToday ? .brand :
                                            (isCurrentMonth ? .primary : Color(.tertiaryLabel)))
                                        )
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .dropDestination(for: String.self) { items, _ in
                            guard !isPast,
                                  let idString = items.first,
                                  let uuid = UUID(uuidString: idString)
                            else { return false }
                            onDropTodo?(uuid, date)
                            return true
                        } isTargeted: { targeting in
                            targetedDate = targeting ? date : nil
                        }
                    } else {
                        Color.clear
                            .frame(height: 42)
                    }
                }
            }
        }
    }

    private var monthDates: [Date?] {
        let startOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: displayMonth))!
        let firstWeekday = cal.component(.weekday, from: startOfMonth) - 1 // 0=일요일
        let range = cal.range(of: .day, in: .month, for: startOfMonth)!

        var dates: [Date?] = Array(repeating: nil, count: firstWeekday)
        for day in 1...range.count {
            dates.append(cal.date(byAdding: .day, value: day - 1, to: startOfMonth))
        }
        // 7의 배수로 패딩
        while dates.count % 7 != 0 { dates.append(nil) }
        return dates
    }
}

// MARK: - 진행 중인 일 카드

struct ActiveTaskCard: View {
    let todo: TodoItem
    let alarmFireDate: Date?
    var sttSummary: String = ""
    var canSwitch: Bool = true
    let onComplete: () -> Void
    let onSwitch: () -> Void

    @State private var isCollapsed = false

    private let cardGradient = LinearGradient(
        stops: [
            .init(color: Color(red: 0xD8/255.0, green: 0xE8/255.0, blue: 0xFF/255.0), location: 0.0),
            .init(color: Color(red: 0x7A/255.0, green: 0xA8/255.0, blue: 0xFF/255.0), location: 0.45),
            .init(color: Color(red: 0x23/255.0, green: 0x7C/255.0, blue: 0xF4/255.0), location: 1.0),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
                if isCollapsed {
                    // 접힌 상태: 제목 + 알람 뱃지를 한 줄에
                    HStack(spacing: 10) {
                        Image(systemName: "megaphone.fill")
                            .font(.title3)
                            .foregroundColor(.white)
                        Text(todo.title)
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .lineLimit(1)
                        Spacer()
                        if let fireDate = alarmFireDate {
                            Label(formattedAlarmTime(fireDate), systemImage: "alarm")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(Color.brand)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.regularMaterial, in: Capsule())
                        }
                    }
                } else {
                    // 펼쳐진 상태: 기존 VStack 레이아웃
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "megaphone.fill")
                            .font(.title3)
                            .foregroundColor(.white)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(todo.title)
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .fixedSize(horizontal: false, vertical: true)
                            if !sttSummary.isEmpty {
                                Text(sttSummary)
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.75))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    if let fireDate = alarmFireDate {
                        HStack {
                            Spacer()
                            Label(formattedAlarmTime(fireDate), systemImage: "alarm")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(Color.brand)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.regularMaterial, in: Capsule())
                        }
                    }

                    HStack(spacing: 10) {
                        Button(action: onComplete) {
                            Label("할 일 완료", systemImage: "checkmark")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(Color.brand)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                        }
                        Button(action: onSwitch) {
                            Label("할 일 교체", systemImage: "arrow.2.squarepath")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.white.opacity(canSwitch ? 0.85 : 0.4))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.white.opacity(canSwitch ? 0.18 : 0.08), in: RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(!canSwitch)
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .padding(16)

            // 접기/펼치기
            Button(action: {
                withAnimation(.easeInOut(duration: 0.2)) { isCollapsed.toggle() }
            }) {
                Image(systemName: isCollapsed ? "chevron.down" : "chevron.up")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white.opacity(0.7))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
        }
        .background(cardGradient)
        .cornerRadius(16)
    }

    private func formattedAlarmTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "a h:mm"
        return formatter.string(from: date)
    }
}

// MARK: - 투두 행 (드래그 가능)

struct TodoRow: View {
    let todo: TodoItem
    var dimmed: Bool = false

    var body: some View {
        Text(todo.title)
            .font(.body)
            .foregroundColor(dimmed ? .secondary : .primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .draggable(todo.id.uuidString) {
                // 드래그 중 표시될 작은 프리뷰
                Text(todo.title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color(.systemBackground))
                    .cornerRadius(20)
                    .shadow(color: .black.opacity(0.15), radius: 6, x: 0, y: 3)
                    .scaleEffect(0.75)
            }
    }
}

// MARK: - 알람 드롭존

struct AlarmDropZone: View {
    let isTargeted: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.brand.opacity(isTargeted ? 0.12 : 0.04))

            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(
                    Color.brand.opacity(isTargeted ? 1.0 : 0.4),
                    style: StrokeStyle(lineWidth: 2, dash: isTargeted ? [] : [8, 5])
                )

            Text("먼저 시작할 일을 여기로 드래그해 주세요.")
                .font(.subheadline)
                .foregroundColor(isTargeted ? .brand : .secondary)
        }
        .frame(height: 80)
        .animation(.easeInOut(duration: 0.15), value: isTargeted)
    }
}

// MARK: - 미래 날짜 알람 설정 프롬프트

struct FutureAlarmPrompt: View {
    let hasTodos: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                Image(systemName: "alarm")
                    .font(.title2)
                    .foregroundColor(hasTodos ? .brand : .secondary)

                VStack(alignment: .leading, spacing: 3) {
                    Text("기상 알람을 설정해주세요")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(hasTodos ? .primary : .secondary)
                    if !hasTodos {
                        Text("먼저 이 날의 할 일을 추가한 후 기상 후 첫 할 일을 설정해주세요")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                if hasTodos {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
            .background(Color.brand.opacity(0.06))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Color.brand.opacity(hasTodos ? 0.5 : 0.2),
                                  style: StrokeStyle(lineWidth: 1.5, dash: [8, 5]))
            )
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
        .disabled(!hasTodos)
    }
}

// MARK: - 다음 할 일 선택 시트

struct NextTodoPickerView: View {
    let todos: [TodoItem]
    let onSelect: (TodoItem) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if todos.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.brand)
                        Text("모든 할 일을 완료했어요!")
                            .font(.headline)
                        Text("오늘 정말 수고했어요 :)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(todos) { todo in
                        Button(action: { onSelect(todo) }) {
                            HStack {
                                Text(todo.title)
                                    .foregroundColor(.primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.secondary)
                                    .font(.caption)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("다음 할 일 선택")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
            }
        }
    }
}

// MARK: - 알람 재설정 뷰

struct RescheduleAlarmView: View {
    let todoTitle: String
    let onReschedule: (Date) async -> Bool
    let onSkip: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedTime: Date = Date().addingTimeInterval(30 * 60)
    @State private var sliderMinutes: Double = 30
    private let minMinutes: Double = 3
    @State private var isScheduling = false
    @State private var showError = false

    private let presets: [(String, Double)] = [
        ("+10분", 10), ("+30분", 30), ("+1시간", 60)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {

                    // 헤더
                    VStack(spacing: 10) {
                        Image(systemName: "clock.badge.exclamationmark.fill")
                            .font(.system(size: 48))
                            .foregroundColor(.orange)
                        Text("시간이 더 필요한가요?")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text(todoTitle)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding(.top, 20)

                    // 시간 선택 휠
                    DatePicker("", selection: $selectedTime, in: Date()..., displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(height: 160)
                        .onChange(of: selectedTime) { _, newTime in
                            // 슬라이더가 만든 변화에 의한 echo 업데이트 방지
                            let minutes = (newTime.timeIntervalSince(Date()) / 60).rounded()
                            guard minutes >= 1, minutes <= 180 else { return }
                            guard abs(minutes - sliderMinutes) > 0.5 else { return }
                            sliderMinutes = minutes
                        }

                    // 빠른 선택 버튼
                    HStack(spacing: 12) {
                        ForEach(presets, id: \.0) { label, minutes in
                            Button(action: { applyMinutes(minutes) }) {
                                Text(label)
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.brand)
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 10)
                                    .background(Color.brand.opacity(0.10), in: Capsule())
                            }
                        }
                    }

                    // 슬라이더
                    VStack(spacing: 10) {
                        HStack {
                            Text("추가 시간")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(sliderLabel)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.brand)
                        }
                        Slider(value: $sliderMinutes, in: minMinutes...180, step: 1)
                            .tint(.brand)
                            .onChange(of: sliderMinutes) { _, minutes in
                                // 슬라이더 → 시간 휠 (단방향, echo 없음)
                                selectedTime = Date().addingTimeInterval(minutes * 60)
                            }
                        HStack {
                            Text("3분")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("3시간")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.horizontal, 20)

                    // 버튼
                    VStack(spacing: 12) {
                        Button(action: {
                            guard !isScheduling else { return }
                            isScheduling = true
                            Task {
                                let success = await onReschedule(selectedTime)
                                await MainActor.run {
                                    isScheduling = false
                                    if success {
                                        dismiss()
                                    } else {
                                        showError = true
                                    }
                                }
                            }
                        }) {
                            HStack(spacing: 8) {
                                if isScheduling {
                                    ProgressView().tint(.white)
                                }
                                Text(isScheduling ? "설정 중..." : "알람 재설정")
                                    .font(.headline)
                                    .foregroundColor(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.brand)
                            .cornerRadius(14)
                        }
                        .disabled(isScheduling)

                        Button(action: {
                            onSkip()
                            dismiss()
                        }) {
                            Text("포기하기")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .disabled(isScheduling)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle("시간 재설정")
            .navigationBarTitleDisplayMode(.inline)
            .alert("알람 재설정 실패", isPresented: $showError) {
                Button("확인", role: .cancel) {}
            } message: {
                Text("알람을 다시 설정하는 데 실패했습니다.\n잠시 후 다시 시도해주세요.")
            }
        }
    }

    private var sliderLabel: String {
        let total = Int(sliderMinutes)
        if total < 60 { return "\(total)분" }
        let h = total / 60
        let m = total % 60
        return m == 0 ? "\(h)시간" : "\(h)시간 \(m)분"
    }

    private func applyMinutes(_ minutes: Double) {
        sliderMinutes = min(minutes, 180)
        selectedTime = Date().addingTimeInterval(minutes * 60)
    }
}

#Preview {
    TodoListContainerView()
        .modelContainer(for: TodoItem.self, inMemory: true)
}
