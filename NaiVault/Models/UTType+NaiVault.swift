//
//  UTType+NaiVault.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import UniformTypeIdentifiers

extension UTType {
    static var naivl: UTType {
        UTType(filenameExtension: "naivl") ?? .data
    }
}
