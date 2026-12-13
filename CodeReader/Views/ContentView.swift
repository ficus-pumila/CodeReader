import SwiftUI

struct ContentView: View {

    @State private var model = ReaderViewModel()

    var body: some View {

        NavigationSplitView {

            SidebarView(model: model)
                .navigationSplitViewColumnWidth(
                    min: 240,
                    ideal: 280,
                    max: 380
                )

        } detail: {

            Group {

                if !model.errorMessage.isEmpty {

                    ScrollView {

                        Text(model.errorMessage)
                            .foregroundStyle(.red)
                            .textSelection(.enabled)
                            .padding()
                    }

                } else if let document = model.selectedDocument {

                    DocumentView(
                        document: document,
                        isAnalyzing: model.isAnalyzing
                    ) { id in

                        Task {
                            await model.regenerate(id: id)
                        }
                    }

                } else if model.isAnalyzing {

                    VStack(spacing: 16) {

                        ProgressView()
                            .controlSize(.large)

                        Text(model.statusMessage)
                            .foregroundStyle(.secondary)
                    }

                } else {

                    ContentUnavailableView(
                        "尚未分析项目",
                        systemImage: "doc.text",
                        description: Text(
                            "选择本地项目，生成结构化技术文档"
                        )
                    )
                }
            }
            .navigationTitle(
                model.repository?.lastPathComponent
                    ?? "CodeReader"
            )
        }
    }
}
#Preview {
    ContentView()
}
