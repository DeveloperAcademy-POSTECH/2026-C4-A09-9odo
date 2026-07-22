//
//  TodoSectionHeaderComponent.swift
//  9odo
//
//  Created by Day Chae on 7/21/26.
//

import SwiftUI

struct TodoSectionHeaderComponent: View {
    let incompleteTodoCount: Int
    let onAddTodo: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            HStack(
                alignment: .firstTextBaseline,
                spacing: 4
            ) {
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

            Button(action: onAddTodo) {
                Image(systemName: "plus")
                    .font(.system(size: 28, weight: .regular))
                    .foregroundStyle(TodoViewColor.actionBlue)
                    .frame(width: 68, height: 38)
                    .glassEffect(
                        .regular.interactive(),
                        in: Capsule()
                    )
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .frame(minHeight: 44)
            .accessibilityLabel("할 일 추가")
            .accessibilityHint("새 할 일을 추가합니다")
        }
        .frame(height: 44)
    }
}

#Preview {
    TodoSectionHeaderComponent(
        incompleteTodoCount: 3,
        onAddTodo: {}
    )
    .padding()
}
