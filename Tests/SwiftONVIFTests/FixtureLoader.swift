import Foundation

func fixture(_ name: String) throws -> Data {
    try Data(contentsOf: Bundle.module.url(forResource: name, withExtension: "xml", subdirectory: "Fixtures")!)
}
