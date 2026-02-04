//
//  EmptyVaultDocument.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI
import UniformTypeIdentifiers

struct EmptyVaultDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.naivl] }

    init() {}

    init(configuration: ReadConfiguration) throws {}

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data())
    }
}
