
import Foundation
import SwiftData

@Model

final class WordModel{
    var engWord : String
    var turkWord: String
    
    init(engWord: String, turkWord: String) {
        self.engWord = engWord
        self.turkWord = turkWord
    }
}

struct WordJSON: Codable {
    let engWord: String
    let turkWord: String
}
