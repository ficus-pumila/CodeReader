import Foundation
import Observation
import AppKit

// 子任务返回的数据
private struct ChapterResult: Sendable {
    let id: UUID
    let result: Result<String, Error>
}

@MainActor
@Observable
final class ReaderViewModel {

    var repository: URL?

    var codexPath = "/opt/homebrew/bin/codex"

    var outline: DocumentOutline?

    var documents: [Document] = []

    var selectedID: UUID?

    var isAnalyzing = false

    var errorMessage = ""

    var statusMessage = ""

    // 最大并发任务数量
    private let maxConcurrentTasks = 2

    // MARK: - 当前文档

    var selectedDocument: Document? {
        documents.first {
            $0.id == selectedID
        }
    }

    // MARK: - 成功数量

    var completedCount: Int {
        documents.filter {
            if case .completed = $0.status {
                return true
            }
            return false
        }.count
    }

    // MARK: - 已结束数量

    var finishedCount: Int {
        documents.filter {
            switch $0.status {
            case .completed, .failed:
                return true
            default:
                return false
            }
        }.count
    }

    // MARK: - 正在运行数量

    var runningCount: Int {
        documents.filter {
            if case .generating = $0.status {
                return true
            }
            return false
        }.count
    }

    // MARK: - 选择项目

    func selectRepository() {

        guard !isAnalyzing else { return }

        let panel = NSOpenPanel()

        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK {

            repository = panel.url

            outline = nil
            documents = []
            selectedID = nil

            errorMessage = ""
            statusMessage = ""
        }
    }

    // MARK: - 分析项目

    func analyze() async {

        guard let repository,
              !isAnalyzing else {
            return
        }

        isAnalyzing = true

        documents = []
        outline = nil
        selectedID = nil
        errorMessage = ""

        defer {
            isAnalyzing = false
            statusMessage = ""
        }

        do {

            // 1. 生成项目目录

            statusMessage = "正在分析项目结构..."

            let result = try await DocumentService
                .generateOutline(
                    repository: repository,
                    codexPath: codexPath
                )

            outline = result

            // 2. 创建文档对象

            documents = result.chapters.map {
                Document(chapter: $0)
            }

            selectedID = documents.first?.id

            // 3. 并发生成所有章节

            await generateDocuments(
                ids: documents.map(\.id)
            )

        } catch {

            errorMessage = error.localizedDescription
        }
    }

    // MARK: - 并发生成文档

    private func generateDocuments(
        ids: [UUID]
    ) async {

        guard let repository,
              let outline else {
            return
        }

        let codexPath = self.codexPath

        // 创建任务输入快照
        let jobs = documents
            .filter { ids.contains($0.id) }
            .map {
                (id: $0.id, chapter: $0.chapter)
            }

        await withTaskGroup(
            of: ChapterResult.self
        ) { group in

            for (index, job) in jobs.enumerated() {

                // 1. 达到并发上限，等待一个任务完成

                if index >= maxConcurrentTasks {

                    if let result = await group.next() {
                        applyResult(result)
                    }
                }

                // 2. 更新文档状态

                updateStatus(
                    id: job.id,
                    status: .generating
                )

                statusMessage =
                    "正在并发生成 \(runningCount) 个章节"

                let id = job.id
                let chapter = job.chapter

                // 3. 添加新的子任务

                group.addTask {

                    do {

                        let markdown = try await DocumentService
                            .generateChapter(
                                chapter: chapter,
                                outline: outline,
                                repository: repository,
                                codexPath: codexPath
                            )

                        return ChapterResult(
                            id: id,
                            result: .success(markdown)
                        )

                    } catch {

                        return ChapterResult(
                            id: id,
                            result: .failure(error)
                        )
                    }
                }
            }

            // 4. 接收剩余任务的结果

            for await result in group {
                applyResult(result)
            }
        }
    }

    // MARK: - 处理子任务结果

    private func applyResult(
        _ output: ChapterResult
    ) {

        guard let index = documents.firstIndex(
            where: { $0.id == output.id }
        ) else {
            return
        }

        switch output.result {

        case .success(let markdown):

            documents[index].markdown = markdown
            documents[index].status = .completed

        case .failure(let error):

            documents[index].status = .failed(
                error.localizedDescription
            )
        }

        statusMessage =
            "正在生成 \(runningCount) 个章节，" +
            "已结束 \(finishedCount)/\(documents.count)"
    }

    // MARK: - 更新文档状态

    private func updateStatus(
        id: UUID,
        status: DocumentStatus
    ) {

        guard let index = documents.firstIndex(
            where: { $0.id == id }
        ) else {
            return
        }

        documents[index].status = status
    }

    // MARK: - 重新生成单篇文档

    func regenerate(id: UUID) async {

        guard !isAnalyzing,
              repository != nil,
              outline != nil,
              documents.contains(where: { $0.id == id })
        else {
            return
        }

        isAnalyzing = true
        errorMessage = ""

        defer {
            isAnalyzing = false
            statusMessage = ""
        }

        await generateDocuments(ids: [id])
    }
}
