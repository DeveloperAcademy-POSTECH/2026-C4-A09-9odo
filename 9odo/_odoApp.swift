//
//  _odoApp.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//

import SwiftUI
import SwiftData

@MainActor
@main
struct _odoApp: App {
    private let modelContainer: ModelContainer

    @State private var todoViewModel: TodoViewModel

    init() {
        // 1. SwiftData 컨테이너 생성
        let container: ModelContainer

        do {
            container = try ModelContainer(for: TodoItem.self)
        } catch {
            fatalError("ModelContainer 생성 실패: \(error)")
        }

        self.modelContainer = container

        // 2. 처음 선택할 날짜 생성
        let initialDate = Calendar.current.date(
            from: DateComponents(
                year: 2026,
                month: 7,
                day: 8
            )
        ) ?? .now

        // 3. 날짜와 ModelContext를 전달하면서 ViewModel 생성
        _todoViewModel = State(
            initialValue: TodoViewModel(
                modelContext: container.mainContext,
                initialDate: initialDate,
                today: initialDate
            )
        )
    }

    var body: some Scene {
        WindowGroup {
            // 4. 생성한 ViewModel을 TodoView에 전달
            TodoView(viewModel: todoViewModel)
        }
        .modelContainer(modelContainer)
    }
}
