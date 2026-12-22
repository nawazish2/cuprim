import CuprimCore
import Foundation

public struct AntigravityProvider: ProviderRuntime {
    public let id = ProviderID.antigravity

    public init() {}

    public func refresh() async throws -> ProviderSnapshot {
        let files = FileManager.default
        let paths = [
            files.homeDirectoryForCurrentUser.appendingPathComponent(".local/bin/agy").path,
            "/opt/homebrew/bin/agy", "/usr/local/bin/agy"
        ]
        guard let path = paths.first(where: files.isExecutableFile(atPath:)) else {
            throw ProviderError.signedOut
        }
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = ["usage", "--json"]
        process.currentDirectoryURL = files.homeDirectoryForCurrentUser
        process.standardInput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        process.standardOutput = output
        try Task.checkCancellation()
        try process.run()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                DispatchQueue.global(qos: .utility).async {
                    do {
                        let data = try output.fileHandleForReading.readToEnd() ?? Data()
                        process.waitUntilExit()
                        guard process.terminationStatus == 0 else { throw ProviderError.unavailable }
                        continuation.resume(returning: try AntigravityQuotaMapping.snapshot(from: data))
                    } catch {
                        continuation.resume(throwing: error)
                    }
                }
            }
        } onCancel: {
            if process.isRunning { process.terminate() }
        }
    }
}
