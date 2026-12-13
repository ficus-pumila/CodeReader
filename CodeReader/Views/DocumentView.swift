//
//  DocumentView.swift
//  CodeReader
//
//  Created by Stewart on 12/13/26.
//

//渲染当前选中的文档
import SwiftUI
import MarkdownUI

struct DocumentView: View {

    let document: Document

    let isAnalyzing: Bool

    let onRegenerate: (UUID) -> Void

    var body: some View {

        VStack(spacing: 0) {

            // MARK: 顶部工具栏

            HStack {

                Text(document.title)
                    .font(.headline)

                Spacer()

                Button {
                    onRegenerate(document.id)
                } label: {
                    Label(
                        "重新生成",
                        systemImage: "arrow.clockwise"
                    )
                }
                .disabled(isAnalyzing)

                Button {
                    NSPasteboard.general.clearContents()

                    NSPasteboard.general.setString(
                        document.markdown,
                        forType: .string
                    )
                } label: {
                    Label(
                        "复制",
                        systemImage: "doc.on.doc"
                    )
                }
                .disabled(document.markdown.isEmpty)
            }
            .padding()

            Divider()

            // MARK: 文档内容

            Group {

                switch document.status {

                case .pending:

                    ContentUnavailableView(
                        "等待生成",
                        systemImage: "clock"
                    )

                case .generating:

                    VStack(spacing: 16) {

                        ProgressView()
                            .controlSize(.large)

                        Text("正在生成当前章节...")
                            .foregroundStyle(.secondary)
                    }

                case .completed:

                    ScrollView {

                        VStack(
                            alignment: .leading,
                            spacing: 24
                        ) {

                            Markdown(document.markdown)
                                .textSelection(.enabled)

                            Divider()

                            sourceFilesView
                        }
                        .frame(
                            maxWidth: 850,
                            alignment: .leading
                        )
                        .padding(32)
                        .frame(maxWidth: .infinity)
                    }

                case .failed(let message):

                    ScrollView {

                        VStack(alignment: .leading, spacing: 16) {

                            Label(
                                "文档生成失败",
                                systemImage: "exclamationmark.circle"
                            )
                            .foregroundStyle(.red)

                            Text(message)
                                .textSelection(.enabled)
                        }
                        .padding()
                    }
                }
            }
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
        }
    }

    // MARK: 相关源码

    private var sourceFilesView: some View {

        VStack(alignment: .leading, spacing: 8) {

            Text("相关源码")
                .font(.headline)

            ForEach(
                document.chapter.sourceFiles,
                id: \.self
            ) { file in

                Label(
                    file,
                    systemImage: "doc.text"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
            }
        }
    }
}

