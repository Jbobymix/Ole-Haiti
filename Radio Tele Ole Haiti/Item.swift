//
//  Item.swift
//  Radio Tele Ole Haiti
//
//  Created by Kengsley on 11/16/25.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
