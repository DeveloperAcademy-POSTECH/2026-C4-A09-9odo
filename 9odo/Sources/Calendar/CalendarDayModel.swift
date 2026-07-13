//
//  CalendarDayModel.swift
//  TodoTest
//
//  Created by Day Chae on 7/13/26.
//

import Foundation

struct CalendarDayModel: Identifiable, Equatable {
    let id: Date
    let date: Date
    let dayNumber: Int
    let weekdayText: String
    let isSelected: Bool
    let isToday: Bool
    let isSunday: Bool
    let isInDisplayedMonth: Bool
}
