
//展示章节目录
import SwiftUI

struct SidebarView: View {

    @Bindable var model: ReaderViewModel

    var body: some View {

        VStack(alignment: .leading, spacing: 12) {

            // MARK: 项目配置

            VStack(alignment: .leading, spacing: 12) {

                Button {
                    model.selectRepository()
                } label: {
                    Label(
                        "选择项目",
                        systemImage: "folder"
                    )
                }
                .disabled(model.isAnalyzing)

                if let repository = model.repository {

                    Text(repository.lastPathComponent)
                        .font(.headline)

                    Text(repository.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                TextField(
                    "Codex 路径",
                    text: $model.codexPath
                )
                .disabled(model.isAnalyzing)

                Button {
                    Task {
                        await model.analyze()
                    }
                } label: {
                    Label(
                        "分析项目",
                        systemImage: "sparkles"
                    )
                }
                .buttonStyle(.borderedProminent)
                .disabled(
                    model.repository == nil ||
                    model.isAnalyzing
                )

                if model.isAnalyzing {

                    if model.documents.isEmpty {

                        ProgressView()

                    } else {

                        ProgressView(
                            value: Double(model.finishedCount),
                            total: Double(model.documents.count)
                        )
                    }

                    Text(model.statusMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if !model.documents.isEmpty {

                    Text(
                        "已生成 \(model.completedCount) / \(model.documents.count)"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .padding()

            Divider()

            // MARK: 文档目录

            List(selection: $model.selectedID) {

                Section("项目文档") {

                    ForEach(model.documents) { document in

                        HStack {

                            Image(systemName: "doc.text")

                            Text(document.title)

                            Spacer()

                            statusView(document.status)
                        }
                        .tag(document.id)
                    }
                }
            }
            .listStyle(.sidebar)
        }
    }

    // MARK: 章节状态图标

    @ViewBuilder
    private func statusView(
        _ status: DocumentStatus
    ) -> some View {

        switch status {

        case .pending:

            Image(systemName: "clock")
                .foregroundStyle(.secondary)

        case .generating:

            ProgressView()
                .controlSize(.small)

        case .completed:

            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)

        case .failed:

            Image(systemName: "exclamationmark.circle")
                .foregroundStyle(.red)
        }
    }
}
