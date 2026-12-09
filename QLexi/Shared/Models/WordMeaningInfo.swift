//
//  WordMeaningInfo.swift
//  QLexi
//

import Foundation

/// AI가 반환한 구조화된 단어 정보
struct WordMeaningInfo: Codable {
    /// 단어의 기본 뜻
    let meaning: String
    /// 문장에서의 사용 설명
    let usage: String
    /// 활용형 (영어 동사/형용사: past/p.p., 해당 없으면 nil)
    let forms: String?
    /// 단어의 원형 (활용형인 경우, 원형과 같으면 nil)
    let baseForm: String?
}
