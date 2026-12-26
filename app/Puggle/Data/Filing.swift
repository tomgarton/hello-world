import CoreData
import SQLite3

/// Where Core Data has filed each record in iCloud, read from its own notes in the database file. Only ever read,
/// never written. Apple's own lookups ask the sync engine, which answers nothing once sync has stopped: just when
/// this is needed.
///
/// Why it matters: a family that has been shared lives in an area ("zone") of its own. After Core Data resets its
/// bookkeeping it files any record it has no note of in the private area instead, even one that belongs to the
/// family. From then on it finds one family in two areas and refuses to send anything (NSCocoaErrorDomain 134060).
struct Filing {
    struct Zone: Hashable {
        let name: String
        let owner: String
        /// For the report: no name or id in full.
        var short: String {
            let area = name.hasPrefix("com.apple.coredata.cloudkit.share.") ? "family \(name.suffix(4))"
                : name == "com.apple.coredata.cloudkit.zone" ? "private" : name
            return area + (owner == "__defaultOwner__" ? "" : " (owner \(owner.suffix(4)))")
        }
    }

    /// By "Event/123": the kind of record and its row.
    private(set) var zones: [String: Zone] = [:]
    /// Core Data's notes about starting over, such as why it last reset.
    private(set) var notes: [String] = []

    init?(url: URL) {
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else { return nil }
        sqlite3_busy_timeout(db, 2000)
        func rows(_ sql: String, _ body: (OpaquePointer) -> Void) -> Bool {
            var statement: OpaquePointer?
            defer { sqlite3_finalize(statement) }
            guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else { return false }
            var step = sqlite3_step(statement)
            while step == SQLITE_ROW { body(statement); step = sqlite3_step(statement) }
            return step == SQLITE_DONE
        }
        func text(_ statement: OpaquePointer, _ column: Int32) -> String {
            sqlite3_column_text(statement, column).map { String(cString: $0) } ?? ""
        }
        var zones: [String: Zone] = [:], notes: [String] = []
        let read = rows("""
            SELECT k.Z_NAME, m.ZENTITYPK, z.ZCKRECORDZONENAME, z.ZCKOWNERNAME FROM ANSCKRECORDMETADATA m
            JOIN Z_PRIMARYKEY k ON k.Z_ENT = m.ZENTITYID JOIN ANSCKRECORDZONEMETADATA z ON z.Z_PK = m.ZRECORDZONE
            """) { zones["\(text($0, 0))/\(sqlite3_column_int64($0, 1))"] = Zone(name: text($0, 2), owner: text($0, 3)) }
        guard read else { return nil }
        _ = rows("""
            SELECT ZKEY, ZBOOLVALUENUM, ZSTRINGVALUE FROM ANSCKMETADATAENTRY
            WHERE ZKEY LIKE '%Reset%' OR ZKEY LIKE '%Bypass%' OR ZKEY LIKE '%ScanFor%'
            """) { notes.append("\(text($0, 0).replacingOccurrences(of: "NSCloudKitMirroringDelegate", with: "")): \(text($0, 1)) \(text($0, 2))") }
        self.zones = zones
        self.notes = notes
    }

    func zone(of id: NSManagedObjectID) -> Zone? {
        let row = id.uriRepresentation().lastPathComponent
        guard !id.isTemporaryID, row.hasPrefix("p"), let name = id.entity.name else { return nil }
        return zones["\(name)/\(row.dropFirst())"]
    }
}

extension FamilyStore {
    /// Entries and rules filed in a different area of iCloud from the family they belong to.
    func misfiled(in filing: Filing) -> [NSManagedObject] {
        guard let family = existingFamily(), let home = filing.zone(of: family.objectID) else { return [] }
        let all = Array(family.events ?? []) as [NSManagedObject] + Array(family.guides ?? [])
        return all.filter { !$0.isDeleted && filing.zone(of: $0.objectID).map { $0 != home } ?? false }
    }

    /// Puts each of these in a fresh record with everything the same, and deletes the old one, in one save: all of
    /// it happens or none of it. The fresh ones have no filing yet, so Core Data files them with their family.
    func refile(_ objects: [NSManagedObject]) throws {
        guard !context.hasChanges else { throw CocoaError(.persistentStoreSaveConflicts) }
        for old in objects where !old.isDeleted && old.managedObjectContext != nil {
            guard let name = old.entity.name, let store = old.objectID.persistentStore else { continue }
            let new = NSEntityDescription.insertNewObject(forEntityName: name, into: context)
            context.assign(new, to: store)
            for key in old.entity.attributesByName.keys { new.setValue(old.value(forKey: key), forKey: key) }
            for key in old.entity.relationshipsByName.keys { new.setValue(old.value(forKey: key), forKey: key) }
            context.delete(old)
        }
        do { try context.save() } catch {
            context.rollback()
            throw error
        }
    }
}
