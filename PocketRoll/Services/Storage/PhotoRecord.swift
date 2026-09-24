import Foundation
import SwiftData

@Model
final class PhotoRecord {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var roll: Int
    var exposure: Int
    var filmRawValue: String
    var isFavorite: Bool

    init(journal: CaptureJournal, roll: Int, exposure: Int) {
        id = journal.id
        createdAt = journal.createdAt
        self.roll = roll
        self.exposure = exposure
        filmRawValue = journal.film.rawValue
        isFavorite = false
    }
}

@Model
final class RollRecord {
    @Attribute(.unique) var number: Int
    var nextExposure: Int

    init(number: Int) {
        self.number = number
        nextExposure = 1
    }
}
