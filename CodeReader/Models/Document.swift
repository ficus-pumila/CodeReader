//
//  Document.swift
//  CodeReader
//
//  Created by Stewart on 12/12/26.
//

//定义单篇文档的数据模型

import Foundation

struct Document: Identifiable {

    let id = UUID()

    let chapter: OutlineChapter

    var markdown: String = ""

    var status: DocumentStatus = .pending

    var title: String {
        chapter.title
    }
}

//文档处理状态
enum DocumentStatus {
    case pending
    case generating
    case completed
    case failed(String)
}
