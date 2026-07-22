//
//  MonthHeaderComponent.swift
//  9odo
//
//  Created by Day Chae on 7/21/26.
//

import SwiftUI

struct MonthHeaderComponent: View {
    let weekOfMonth: Int

    var body: some View {
        HStack(alignment: .center) {
            Text(verbatim: "\(weekOfMonth)주차")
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
}

#Preview {
    MonthHeaderComponent(weekOfMonth: 2)
}
