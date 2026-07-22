//
//  WeekDateStripComponent.swift
//  9odo
//
//  Created by Day Chae on 7/21/26.
//

import SwiftUI

struct WeekDateStripComponent: View {
    let selectedDay: Int
    let onSelect: (Int) -> Void

    var body: some View {
        HStack(spacing: 0) {
            dateCell(day: 6, weekday: "월", isSunday: false)
            dateCell(day: 7, weekday: "화", isSunday: false)
            dateCell(day: 8, weekday: "수", isSunday: false)
            dateCell(day: 9, weekday: "목", isSunday: false)
            dateCell(day: 10, weekday: "금", isSunday: false)
            dateCell(day: 12, weekday: "토", isSunday: false)
            dateCell(day: 13, weekday: "일", isSunday: true)
        }
        .frame(height: 96)
    }

    private func dateCell(
        day: Int,
        weekday: String,
        isSunday: Bool
    ) -> some View {
        DateCellComponent(
            day: day,
            weekday: weekday,
            isSelected: selectedDay == day,
            isSunday: isSunday
        ) {
            onSelect(day)
        }
    }
}

#Preview {
    WeekDateStripComponent(
        selectedDay: 8,
        onSelect: { _ in }
    )
    .padding()
}
