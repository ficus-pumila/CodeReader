import Foundation

struct CodexService {

    nonisolated static func execute(
        repository: URL,
        codexPath: String,
        prompt: String,
        schema: String? = nil
    ) async throws -> String {

        try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<String, Error>) in

            DispatchQueue.global(qos: .userInitiated).async {

                do {
                    let directory = FileManager.default
                        .temporaryDirectory
                        .appendingPathComponent(UUID().uuidString)

                    try FileManager.default.createDirectory(
                        at: directory,
                        withIntermediateDirectories: true
                    )

                    defer {
                        try? FileManager.default.removeItem(
                            at: directory
                        )
                    }

                    let outputURL = directory
                        .appendingPathComponent("output.txt")

                    let process = Process()
                    let pipe = Pipe()

                    process.executableURL = URL(
                        fileURLWithPath: codexPath
                    )

                    process.currentDirectoryURL = repository

                    // 配置环境变量
                    var environment = ProcessInfo.processInfo.environment

                    let binDirectory = URL(
                        fileURLWithPath: codexPath
                    )
                    .deletingLastPathComponent().path

                    environment["PATH"] = [
                        binDirectory,
                        "/opt/homebrew/bin",
                        "/usr/local/bin",
                        environment["PATH"] ?? "/usr/bin:/bin"
                    ].joined(separator: ":")

                    process.environment = environment

                    // 基础参数
                    var arguments = [
                        "-a", "never",
                        "exec",
                        "--sandbox", "read-only",
                        "--skip-git-repo-check",
                        "--output-last-message",
                        outputURL.path
                    ]

                    // 如果需要结构化输出
                    if let schema {
                        let schemaURL = directory
                            .appendingPathComponent("schema.json")

                        try schema.write(
                            to: schemaURL,
                            atomically: true,
                            encoding: .utf8
                        )

                        arguments += [
                            "--output-schema",
                            schemaURL.path
                        ]
                    }

                    arguments.append(prompt)

                    process.arguments = arguments

                    process.standardOutput = pipe
                    process.standardError = pipe
                    process.standardInput = FileHandle.nullDevice

                    try process.run()

                    let data = pipe.fileHandleForReading
                        .readDataToEndOfFile()

                    process.waitUntilExit()

                    guard process.terminationStatus == 0 else {

                        let log = String(
                            decoding: data,
                            as: UTF8.self
                        )

                        throw NSError(
                            domain: "CodexService",
                            code: Int(process.terminationStatus),
                            userInfo: [
                                NSLocalizedDescriptionKey:
                                    String(log.suffix(4000))
                            ]
                        )
                    }

                    let result = try String(
                        contentsOf: outputURL,
                        encoding: .utf8
                    )

                    continuation.resume(returning: result)

                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}
