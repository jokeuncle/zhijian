import Foundation

/// Reasons and evidence describe the current decision. They are never persisted
/// as if they were part of the user's source or personal interpretation.
public struct EntryProposal: Decodable, Sendable {
    public enum Trigger: String, Codable, CaseIterable, Sendable {
        case repeated, decision, confusion, prerequisite, explicit, mention
    }
    public let entry: EntryDraft
    public let trigger: Trigger
    public let useCase: String
    public let grounded: Bool
}

public struct EntryAssessment: Encodable, Sendable {
    public struct Match: Encodable, Sendable {
        let id: String
        let title: String
        let inTrash: Bool
    }
    public enum Verdict: String, Encodable, Sendable { case skip, hold, checkExisting, candidate }
    public let verdict: Verdict
    public let issues: [String]
    public let matches: [Match]

    static func key(_ value: String) -> String {
        value.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                      locale: Locale(identifier: "en_US_POSIX"))
            .filter { !$0.isWhitespace }
    }

    static func assess(_ proposal: EntryProposal, matches: [Match]) -> EntryAssessment {
        let draft = proposal.entry
        var issues: [String] = []
        if proposal.trigger == .mention { issues.append("只在材料中出现，缺少学习或复用理由。") }
        if key(proposal.useCase).isEmpty { issues.append("补充下次会用它判断或解释什么。") }
        if !proposal.grounded { issues.append("依据不足，先核实解释和适用范围。") }
        if [draft.sourceTitle, draft.sourceURL, draft.sourceExcerpt].allSatisfy({ key($0).isEmpty }) {
            issues.append("补充真实出处或笔记语境，不编造链接。")
        }
        do { _ = try draft.validated() } catch { issues.append(error.localizedDescription) }
        let summary = key(draft.summary)
        let names = ([draft.title, draft.english] + draft.aliases).map(key).filter { !$0.isEmpty }
        if names.contains(summary) || ["待补充","暂无","todo","tbd","待确认"].contains(summary) {
            issues.append("请用一句话讲清含义和作用，避免只复述词名。")
        }
        if ![draft.details, draft.analogy, draft.caveat].contains(where: {
            let value = key($0)
            return !value.isEmpty && value != summary && !names.contains(value)
        }) {
            issues.append("补一个能验证理解的具体例子、差异或适用边界。")
        }
        if !matches.isEmpty { issues.append("有同名、英文名或别名匹配，先读原条判断是否同义或需要恢复。") }
        let verdict: Verdict
        if proposal.trigger == .mention { verdict = .skip }
        else if !matches.isEmpty { verdict = .checkExisting }
        else if !issues.isEmpty { verdict = .hold }
        else { verdict = .candidate }
        return EntryAssessment(verdict: verdict, issues: issues, matches: matches)
    }
}
