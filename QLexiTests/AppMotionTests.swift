@testable import QLexi
import SwiftUI
import XCTest

final class AppMotionTests: XCTestCase {
    func testMotionPoliciesUseApprovedEaseOutDurations() {
        XCTAssertEqual(AppMotion.feedbackDuration, 0.12)
        XCTAssertEqual(AppMotion.stateChangeDuration, 0.16)
        XCTAssertEqual(AppMotion.sidebarDuration, 0.18)
        XCTAssertEqual(
            AppMotion.feedbackAnimation,
            .easeOut(duration: AppMotion.feedbackDuration)
        )
        XCTAssertEqual(
            AppMotion.stateChangeAnimation,
            .easeOut(duration: AppMotion.stateChangeDuration)
        )
    }

    func testSidebarMotionDisablesSpatialAnimationForReduceMotion() {
        XCTAssertNil(AppMotion.sidebarAnimation(reduceMotion: true))
        XCTAssertEqual(
            AppMotion.sidebarAnimation(reduceMotion: false),
            .easeOut(duration: AppMotion.sidebarDuration)
        )
    }

    func testSubtlePresentationRemovesOffsetForReduceMotion() {
        XCTAssertEqual(AppMotion.subtleOffset, AppSpacing.xSmall)
        XCTAssertEqual(
            AppMotion.subtleActivePresentation(reduceMotion: false, offset: AppMotion.subtleOffset),
            .init(opacity: 0, offsetY: -AppSpacing.xSmall)
        )
        XCTAssertEqual(
            AppMotion.subtleActivePresentation(reduceMotion: true, offset: AppMotion.subtleOffset),
            .init(opacity: 0, offsetY: 0)
        )
        XCTAssertEqual(AppMotionPresentation.identity, .init(opacity: 1, offsetY: 0))
    }

    func testWordTokenPaddingDoesNotChangeWithSelection() {
        XCTAssertEqual(WordTokenizedView.tokenHorizontalPadding, 2)
        XCTAssertEqual(WordTokenizedView.tokenLineSpacing, AppSpacing.xSmall)
    }

    func testTranslationResultPhasePreservesExistingPriority() {
        XCTAssertEqual(
            TranslationResultPhase.resolve(
                isStreaming: true,
                hasResult: true,
                isLoading: true,
                hasError: true
            ),
            .streaming
        )
        XCTAssertEqual(
            TranslationResultPhase.resolve(
                isStreaming: false,
                hasResult: true,
                isLoading: true,
                hasError: true
            ),
            .result
        )
        XCTAssertEqual(
            TranslationResultPhase.resolve(
                isStreaming: false,
                hasResult: false,
                isLoading: true,
                hasError: true
            ),
            .loading
        )
        XCTAssertEqual(
            TranslationResultPhase.resolve(
                isStreaming: false,
                hasResult: false,
                isLoading: false,
                hasError: true
            ),
            .error
        )
        XCTAssertEqual(
            TranslationResultPhase.resolve(
                isStreaming: false,
                hasResult: false,
                isLoading: false,
                hasError: false
            ),
            .ready
        )
    }

    func testDirectTranslationPhasePreservesHUDStatePriority() {
        XCTAssertEqual(
            DirectTranslationPhase.resolve(
                isLoading: true,
                hasStreamingText: false,
                isStreaming: false,
                hasError: false,
                hasDisplayText: false
            ),
            .loading
        )
        XCTAssertEqual(
            DirectTranslationPhase.resolve(
                isLoading: false,
                hasStreamingText: false,
                isStreaming: false,
                hasError: true,
                hasDisplayText: false
            ),
            .error
        )
        XCTAssertEqual(
            DirectTranslationPhase.resolve(
                isLoading: true,
                hasStreamingText: true,
                isStreaming: true,
                hasError: false,
                hasDisplayText: true
            ),
            .result
        )
        XCTAssertEqual(
            DirectTranslationPhase.resolve(
                isLoading: false,
                hasStreamingText: false,
                isStreaming: false,
                hasError: false,
                hasDisplayText: false
            ),
            .empty
        )
    }

    func testCollectionPanelPhasesPreserveStatePriority() {
        XCTAssertEqual(
            HistoryPanelPhase.resolve(
                isLoading: true,
                hasItems: false,
                hasError: true,
                hasVisibleItems: false
            ),
            .loading
        )
        XCTAssertEqual(
            HistoryPanelPhase.resolve(
                isLoading: false,
                hasItems: false,
                hasError: true,
                hasVisibleItems: false
            ),
            .error
        )
        XCTAssertEqual(
            VocabularyPanelPhase.resolve(
                isLoading: false,
                hasItems: false,
                hasError: false,
                hasVisibleItems: false
            ),
            .empty
        )
        XCTAssertEqual(
            VocabularyPanelPhase.resolve(
                isLoading: false,
                hasItems: true,
                hasError: false,
                hasVisibleItems: false
            ),
            .noResults
        )
        XCTAssertEqual(
            VocabularyPanelPhase.resolve(
                isLoading: false,
                hasItems: true,
                hasError: false,
                hasVisibleItems: true
            ),
            .hidden
        )
    }
}
