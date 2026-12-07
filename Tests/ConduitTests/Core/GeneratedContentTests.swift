import Foundation
import Testing
@testable import ConduitAdvanced

@Suite("GeneratedContent Deterministic Serialization Tests")
struct GeneratedContentTests {

    @Test("jsonString sorts top-level and nested object keys deterministically")
    func jsonStringSortsKeysDeterministically() throws {
        let raw = #"{"zeta":1,"goal":"Inspect packages","context":"Voice request","nested":{"b":true,"a":false},"list":[{"y":2,"x":1}]}"#
        let expected = #"{"context":"Voice request","goal":"Inspect packages","list":[{"x":1,"y":2}],"nested":{"a":false,"b":true},"zeta":1}"#

        for _ in 0..<25 {
            let content = try GeneratedContent(json: raw)
            #expect(content.jsonString == expected)
        }
    }

    @Test("fromJSONValue sorts orderedKeys deterministically for Equatable stability")
    func fromJSONValueSortsOrderedKeysDeterministically() throws {
        let raw = #"{"delta":"d","alpha":"a","charlie":{"z":1,"m":2},"bravo":"b"}"#
        let baseline = try GeneratedContent(json: raw)

        guard case .structure(let properties, let orderedKeys) = baseline.kind else {
            Issue.record("Expected .structure kind")
            return
        }
        #expect(orderedKeys == ["alpha", "bravo", "charlie", "delta"])

        if case .structure(_, let nestedKeys) = properties["charlie"]?.kind {
            #expect(nestedKeys == ["m", "z"])
        } else {
            Issue.record("Expected nested .structure for key 'charlie'")
        }

        for _ in 0..<25 {
            let parsed = try GeneratedContent(json: raw)
            #expect(parsed == baseline)
        }
    }

    @Test("Transcript.ToolCall argumentsString stays sorted across repeated parses")
    func toolCallArgumentsStringStaysSorted() throws {
        let raw = #"{"goal":"List installed packages","context":"User asked via voice","metadata":{"z":"last","a":"first"}}"#
        let expected = #"{"context":"User asked via voice","goal":"List installed packages","metadata":{"a":"first","z":"last"}}"#

        for _ in 0..<25 {
            let toolCall = try Transcript.ToolCall(
                id: "call_1",
                toolName: "delegate_to_agent",
                argumentsJSON: raw
            )
            #expect(toolCall.argumentsString == expected)
        }
    }
}
