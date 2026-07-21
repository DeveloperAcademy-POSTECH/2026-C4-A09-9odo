//
//  EmptyTodoMessageComponent.swift
//  9odo
//
//  Created by Day Chae on 7/21/26.
//

import SwiftUI

struct EmptyTodoMessageComponent: View {
    let isFutureDateSelected: Bool

    var body: some View {
        Text(
            isFutureDateSelected
                ? "할 일을 미리 추가해 보세요."
                : "오늘의 할 일을 추가해 보세요."
        )
        .font(.system(size: 17, weight: .semibold))
        .tracking(-0.43)
        .foregroundStyle(TodoViewColor.placeholderText)
        .lineLimit(1)
        .frame(maxWidth: .infinity)
        .frame(height: 22, alignment: .center)
    }
}

#Preview {
    VStack(spacing: 24) {
        EmptyTodoMessageComponent(
            isFutureDateSelected: false
        )

        EmptyTodoMessageComponent(
            isFutureDateSelected: true
        )
    }
    .padding()
}
