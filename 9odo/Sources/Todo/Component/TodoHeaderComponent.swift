//
//  TodoHeaderComponent.swift
//  9odo
//
//  Created by Day Chae on 7/21/26.
//

import SwiftUI

struct TodoHeaderComponent: View {
    let weekday: String
    let year: Int
    let month: Int

    var body: some View {
        HStack(alignment: .top) {
            Text(weekday)
                .font(.system(size: 56, weight: .bold))
                .tracking(0.4)
                .foregroundStyle(TodoViewColor.primaryText)
                .lineLimit(1)
                .frame(height: 67, alignment: .center)

            Spacer()

            VStack(alignment: .trailing, spacing: 0) {
                Text("\(year)")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(TodoViewColor.secondaryText)
                    .lineLimit(1)
                    .frame(height: 28, alignment: .center)

                Text("\(month)월")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(TodoViewColor.lightText)
                    .lineLimit(1)
                    .frame(height: 28, alignment: .center)
            }
        }
    }
}

#Preview {
    TodoHeaderComponent(
        weekday: "Wed",
        year: 2026,
        month: 7
    )
    .padding()
}
