//
//  ContentView.swift
//  XianZai
//
//  Created by mike willard on 7/16/26.
//

import SwiftUI

struct ContentView: View {
    @State private var locationStore = LocationStore()

    var body: some View {
        TimelineView(.everyMinute) { context in
            let time = ChineseTime(date: context.date)
            VStack(spacing: 24) {
                Spacer()
                VStack(spacing: 12) {
                    Text(time.sentenceCharacters)
                        .font(.system(size: 44, weight: .bold))
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                    Text(time.sentencePinyin)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Text(context.date, style: .time)
                        .font(.headline)
                        .foregroundStyle(.tertiary)
                }
                Spacer()
                VStack(spacing: 8) {
                    Label("Add the Lock Screen widget", systemImage: "clock.badge")
                        .font(.headline)
                    Text("Touch and hold your Lock Screen, tap Customize, then add the XianZai widget to practice the time in Chinese all day.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 16))
            }
            .padding()
        }
        .onAppear { locationStore.refresh() }
    }
}

#Preview {
    ContentView()
}
