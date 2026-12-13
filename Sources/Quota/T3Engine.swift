import Foundation
import JavaScriptCore

/// Runs the extracted upstream arithmetic in macOS JavaScriptCore, with no browser or Node runtime.
final class T3Engine {
    private let context: JSContext
    private var exception: String?
    init() throws {
        guard let context = JSContext(), let source = QuotaResources.bundle.url(forResource: "T3Usage", withExtension: "js") else { throw UsageFailure("T3 usage engine is missing.") }
        self.context = context
        context.exceptionHandler = { [weak self] _, error in self?.exception = error?.toString() }
        context.evaluateScript(try String(contentsOf: source, encoding: .utf8))
        if exception != nil { throw UsageFailure("T3 usage engine could not initialize.") }
    }
    func call(_ method: String, json: Data) throws -> Data {
        exception = nil
        guard let input = String(data: json, encoding: .utf8),
              let result = context.objectForKeyedSubscript("T3Usage")?.invokeMethod(method, withArguments: [input])?.toString(), exception == nil,
              let data = result.data(using: .utf8) else { throw UsageFailure("T3 usage calculation failed.") }
        return data
    }
    func call(_ method: String, object: [String: Any]) throws -> Data { try call(method, json: JSONSerialization.data(withJSONObject: object)) }
}


actor T3PoolEngine {
    private var engine: T3Engine?
    func pools(_ accounts: [T3LimitAccount]) throws -> [T3Pool] {
        let engine = try self.engine ?? T3Engine()
        self.engine = engine
        let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(accounts))
        let data = try engine.call("poolJSON", object: ["accounts": object, "now": Date().timeIntervalSince1970 * 1000])
        let decoded = try JSONDecoder().decode([T3Pool].self, from: data)
        return T3Provider.allCases.compactMap { provider in decoded.first { $0.driver == provider.driver } }
    }
}
