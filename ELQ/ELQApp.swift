//
//  ELQApp.swift
//  ELQ
//
//  Created by BongChun An on 1/18/26.
//

import SwiftUI

@main
struct ELQApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // 메뉴바 전용 앱이므로 Scene을 최소화
        // 설정은 메인 창 안에서 NavigationTab.settings로 표시한다
        WindowGroup {
            EmptyView()
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 0, height: 0)
        .windowStyle(.hiddenTitleBar)
    }
}
