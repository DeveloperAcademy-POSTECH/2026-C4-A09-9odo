//
//  AlarmView.swift
//  TodoTest
//
//  Created by Day Chae on 7/13/26.
//

import SwiftUI

struct AlarmView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("알람")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(AlarmViewColor.text)

            alarmCard
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 20)
        .background(AlarmViewColor.background)
    }

    private var alarmCard: some View {
        HStack(spacing: 16) {
            Image(systemName: "sun.horizon.fill")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(AlarmViewColor.sun)
                .frame(width: 30, height: 30)

            Text("기상시간")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AlarmViewColor.background)

            Spacer()

            HStack(spacing: 6) {
                Image(systemName: "clock.fill")
                    .font(.system(size: 17, weight: .semibold))

                Text("AM 08:30")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(AlarmViewColor.background)
        }
        .padding(.horizontal, 24)
        .frame(height: 64)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AlarmViewColor.main)
                .shadow(color: AlarmViewColor.shadow, radius: 12, x: 0, y: 8)
        )
    }
}

private enum AlarmViewColor {
    static let main = Color(red: 0.2, green: 0.529, blue: 1.0)
    static let text = Color(red: 0.067, green: 0.067, blue: 0.067)
    static let sun = Color(red: 1.0, green: 0.86, blue: 0.18)
    static let shadow = Color.black.opacity(0.18)
    static let background = Color.white
}

#Preview(traits: .sizeThatFitsLayout) {
    AlarmView()
}
