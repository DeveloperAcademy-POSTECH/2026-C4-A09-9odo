//
//  TodoListComponent.swift
//  9odo
//
//  Created by Day Chae on 7/21/26.
//

import SwiftUI

struct TodoListComponent: View {
    let incompleteTodos: [TodoItem]
    let completedTodos: [TodoItem]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(incompleteTodos) { todo in
                    TodoRowComponent(todo: todo)
                }

                ForEach(completedTodos) { todo in
                    TodoRowComponent(todo: todo)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

#Preview {
    let firstTodo = TodoItem(
        title: "첫 번째 할 일이에요.",
        date: .now,
        order: 0
    )
    let secondTodo = TodoItem(
        title: "두 번째 할 일이에요.",
        date: .now,
        order: 1
    )
    let completedTodo = TodoItem(
        title: "완료된 할 일이에요.",
        date: .now,
        order: 2
    )
    completedTodo.isCompleted = true

    return TodoListComponent(
        incompleteTodos: [
            firstTodo,
            secondTodo
        ],
        completedTodos: [
            completedTodo
        ]
    )
    .padding()
}
