//
//  _odoApp.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//

import SwiftUI
import SwiftData

@main
struct _odoApp: App {
    var body: some Scene {
        WindowGroup {
            TodoListContainerView()
        }
        .modelContainer(for: TodoItem.self)
    }
}
