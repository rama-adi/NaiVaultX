//
//  UTType+NaiVault.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import UniformTypeIdentifiers

extension UTType {
    nonisolated static var naivl: UTType {
        UTType(filenameExtension: "naivl") ?? .data
    }
}
