import Foundation

public enum AntigravityQuotaMapping {
    private struct Response: Decodable {
        struct Command: Decodable { let data: Quota }
        struct Quota: Decodable { let groups: [Group] }
        struct Group: Decodable {
            let name: String
            let buckets: [Bucket]
        }
        struct Bucket: Decodable {
            let id: String
            let window: String
            let remainingFraction: Double?
            let resetTime: String?
        }
        let command: Command
    }

    public static func snapshot(from data: Data, at date: Date = .now) throws -> ProviderSnapshot {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let response = try? decoder.decode(Response.self, from: data) else {
            throw ProviderError.decode
        }
        var metrics: [Metric] = []
        for group in response.command.data.groups {
            let name = switch group.name.lowercased() {
            case "gemini models": "Gemini"
            case "claude and gpt models": "Claude/GPT"
            default: group.name
            }
            // Present the short window before the weekly limit for each family.
            for bucket in group.buckets.sorted(by: { $0.window == "5h" && $1.window != "5h" }) {
                let label = name + " " + bucket.window
                metrics.append(Metric(
                    id: "agy:\(group.name):\(bucket.id):\(bucket.window)",
                    label: label,
                    usedFraction: bucket.remainingFraction.map { 1 - Utilization.clamp01($0) },
                    resetsAt: ISO8601Parsing.date(from: bucket.resetTime)
                ))
            }
        }
        guard metrics.contains(where: { $0.usedFraction != nil }) else { throw ProviderError.decode }
        return ProviderSnapshot(id: .antigravity, metrics: metrics, status: .ok, fetchedAt: date)
    }
}
