//
//  CalendarView.swift
//  TodoTest
//
//  Created by Day Chae on 7/10/26.
//

import SwiftUI

@MainActor
struct CalendarView: View {
    @State private var viewModel: CalendarViewModel

    init() {
        self._viewModel = State(initialValue: CalendarViewModel())
    }

    init(viewModel: CalendarViewModel) {
        self._viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            monthHeader
            dayStrip
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 12)
        .background(CalendarViewColor.background)
    }

    private var header: some View {
        HStack(alignment: .top) {
            HStack(alignment: .top, spacing: 8) {
                Text(viewModel.titleWeekdayText)
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(CalendarViewColor.text)
                    .lineLimit(1)

                Circle()
                    .fill(CalendarViewColor.main)
                    .frame(width: 29, height: 29)
                    .padding(.top, 14)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(viewModel.monthText)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(CalendarViewColor.secondaryText)

                Text(viewModel.yearText)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(CalendarViewColor.lightText)
            }
        }
    }

    private var monthHeader: some View {
        HStack(alignment: .center) {
            Text(viewModel.koreanMonthTitle)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(CalendarViewColor.text)

            Spacer()

            Button {
                viewModel.selectDate(Date())
            } label: {
                Image(systemName: "calendar")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(CalendarViewColor.background)
                    .frame(width: 50, height: 25)
                    .background(
                        Capsule()
                            .fill(CalendarViewColor.main)
                    )
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("오늘 날짜로 이동")
        }
    }

    private var dayStrip: some View {
        GeometryReader { proxy in
            let cellWidth = proxy.size.width / CGFloat(viewModel.visibleDays.count)

            HStack(spacing: 0) {
                ForEach(viewModel.visibleDays) { day in
                    Button {
                        viewModel.selectDate(day.date)
                    } label: {
                        dayCell(day, width: cellWidth)
                    }
                    .buttonStyle(.plain)
                    .frame(width: cellWidth)
                    .accessibilityLabel("\(day.dayNumber)일 \(day.weekdayText)요일")
                }
            }
        }
        .frame(height: 96)
    }

    private func dayCell(_ day: CalendarDayModel, width: CGFloat) -> some View {
        VStack(spacing: 10) {
            Text("\(day.dayNumber)")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(dayNumberColor(for: day))
                .frame(height: 34)

            Text(day.weekdayText)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(weekdayColor(for: day))
                .frame(height: 22)
        }
        .frame(width: min(width, 70), height: 96)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(CalendarViewColor.background)
                .overlay {
                    if day.isSelected {
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(CalendarViewColor.selectionBorder, lineWidth: 4)
                    }
                }
        )
    }

    private func dayNumberColor(for day: CalendarDayModel) -> Color {
        if day.isSelected {
            return CalendarViewColor.text
        }

        if day.isSunday {
            return CalendarViewColor.sunday
        }

        return CalendarViewColor.lightText
    }

    private func weekdayColor(for day: CalendarDayModel) -> Color {
        if day.isSunday {
            return CalendarViewColor.sunday
        }

        return CalendarViewColor.lightText
    }
}

private enum CalendarViewColor {
    static let main = Color("MainColor")
    static let selectionBorder = Color(red: 0.6, green: 0.769, blue: 1.0)
    static let text = Color(red: 0.067, green: 0.067, blue: 0.067)
    static let secondaryText = Color(red: 0.48, green: 0.48, blue: 0.48)
    static let lightText = Color(red: 0.69, green: 0.69, blue: 0.69)
    static let sunday = Color(red: 1.0, green: 0.42, blue: 0.45)
    static let background = Color.white
}

#Preview(traits: .sizeThatFitsLayout) {
    CalendarView(
        viewModel: CalendarViewModel(
            selectedDate: Calendar(identifier: .gregorian).date(
                from: DateComponents(year: 2026, month: 7, day: 8)
            ) ?? Date()
        )
    )
}
