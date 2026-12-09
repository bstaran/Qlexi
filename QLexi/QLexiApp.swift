//
//  QLexiApp.swift
//  QLexi
//
//  Created by BongChun An on 1/18/26.
//

import SwiftUI

@main
struct QLexiApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @AppStorage(AppLanguage.storageKey) private var appLanguageRaw = AppLanguage.defaultLanguage.rawValue

    private var resolvedLanguage: ResolvedAppLanguage {
        (AppLanguage(rawValue: appLanguageRaw) ?? AppLanguage.defaultLanguage).resolved()
    }

    var body: some Scene {
        // 메뉴바 전용 앱이므로 Scene을 최소화
        // 설정은 별도 Settings scene 없이 메인 창 SettingsWorkspace로 표시한다
        WindowGroup {
            EmptyView()
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 0, height: 0)
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button(resolvedLanguage.text(ko: "설정...", en: "Settings...")) {
                    appDelegate.openSettings()
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}
