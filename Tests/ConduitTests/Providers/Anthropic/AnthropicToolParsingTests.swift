// AnthropicToolParsingTests.swift
// Conduit Tests
//
// Tests for Anthropic tool call response parsing.
// TDD Red Phase: These tests should fail until implementation is complete.

#if CONDUIT_TRAIT_ANTHROPIC
import Foundation
import Testing
@testable import ConduitAdvanced

// MARK: - Test Suite

@Suite("Anthropic Tool Parsing Tests")
struct AnthropicToolParsingTests {

    // MARK: - ContentBlock Parsing Tests

    @Suite("ContentBlock Decoding")
    struct ContentBlockDecodingTests {

        @Test("Decode text content block")
        func decodeTextContentBlock() throws {
            let json = """
            {
                "type": "text",
                "text": "I'll check the weather for you."
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }

            let block = try JSONDecoder().decode(
                AnthropicMessagesResponse.ContentBlock.self,
                from: data
            )

            #expect(block.type == "text")
            #expect(block.text == "I'll check the weather for you.")
        }

        @Test("Decode tool_use content block")
        func decodeToolUseContentBlock() throws {
            let json = """
            {
                "type": "tool_use",
                "id": "toolu_01ABC123",
                "name": "get_weather",
                "input": {"city": "San Francisco", "units": "celsius"}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }

            let block = try JSONDecoder().decode(
                AnthropicMessagesResponse.ContentBlock.self,
                from: data
            )

            #expect(block.type == "tool_use")
            #expect(block.id == "toolu_01ABC123")
            #expect(block.name == "get_weather")
            #expect(block.input != nil)
        }

        @Test("Decode tool_use with complex nested input")
        func decodeToolUseWithComplexInput() throws {
            let json = """
            {
                "type": "tool_use",
                "id": "toolu_01XYZ789",
                "name": "search_database",
                "input": {
                    "query": "swift programming",
                    "filters": {
                        "language": "en",
                        "year": 2024
                    },
                    "limit": 10,
                    "include_metadata": true
                }
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }

            let block = try JSONDecoder().decode(
                AnthropicMessagesResponse.ContentBlock.self,
                from: data
            )

            #expect(block.type == "tool_use")
            #expect(block.id == "toolu_01XYZ789")
            #expect(block.name == "search_database")
            #expect(block.input != nil)
        }

        @Test("Decode tool_use with empty input")
        func decodeToolUseWithEmptyInput() throws {
            let json = """
            {
                "type": "tool_use",
                "id": "toolu_01EMPTY",
                "name": "get_current_time",
                "input": {}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }

            let block = try JSONDecoder().decode(
                AnthropicMessagesResponse.ContentBlock.self,
                from: data
            )

            #expect(block.type == "tool_use")
            #expect(block.id == "toolu_01EMPTY")
            #expect(block.name == "get_current_time")
            #expect(block.input != nil)
        }
    }

    // MARK: - Full Response Parsing Tests

    @Suite("Full Response Parsing")
    struct FullResponseParsingTests {

        @Test("Parse response with single tool_use block")
        func parseSingleToolUseBlock() throws {
            let json = """
            {
                "id": "msg_123",
                "type": "message",
                "role": "assistant",
                "content": [
                    {"type": "text", "text": "I'll get the weather."},
                    {"type": "tool_use", "id": "toolu_01", "name": "get_weather", "input": {"city": "SF"}}
                ],
                "model": "claude-sonnet-4-5-20250929",
                "stop_reason": "tool_use",
                "usage": {"input_tokens": 100, "output_tokens": 50}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }

            let response = try JSONDecoder().decode(
                AnthropicMessagesResponse.self,
                from: data
            )

            #expect(response.content.count == 2)
            #expect(response.stopReason == "tool_use")

            // First block should be text
            let textBlock = response.content[0]
            #expect(textBlock.type == "text")
            #expect(textBlock.text == "I'll get the weather.")

            // Second block should be tool_use
            let toolBlock = response.content[1]
            #expect(toolBlock.type == "tool_use")
            #expect(toolBlock.id == "toolu_01")
            #expect(toolBlock.name == "get_weather")
        }

        @Test("Parse response with multiple tool_use blocks")
        func parseMultipleToolUseBlocks() throws {
            let json = """
            {
                "id": "msg_456",
                "type": "message",
                "role": "assistant",
                "content": [
                    {"type": "tool_use", "id": "toolu_01", "name": "get_weather", "input": {"city": "SF"}},
                    {"type": "tool_use", "id": "toolu_02", "name": "get_time", "input": {"timezone": "PST"}}
                ],
                "model": "claude-sonnet-4-5-20250929",
                "stop_reason": "tool_use",
                "usage": {"input_tokens": 100, "output_tokens": 80}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }

            let response = try JSONDecoder().decode(
                AnthropicMessagesResponse.self,
                from: data
            )

            #expect(response.content.count == 2)
            #expect(response.stopReason == "tool_use")

            #expect(response.content[0].type == "tool_use")
            #expect(response.content[0].id == "toolu_01")
            #expect(response.content[0].name == "get_weather")

            #expect(response.content[1].type == "tool_use")
            #expect(response.content[1].id == "toolu_02")
            #expect(response.content[1].name == "get_time")
        }

        @Test("Parse text-only response has no tool_use")
        func parseTextOnlyResponse() throws {
            let json = """
            {
                "id": "msg_789",
                "type": "message",
                "role": "assistant",
                "content": [
                    {"type": "text", "text": "Hello! How can I help you today?"}
                ],
                "model": "claude-sonnet-4-5-20250929",
                "stop_reason": "end_turn",
                "usage": {"input_tokens": 50, "output_tokens": 10}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }

            let response = try JSONDecoder().decode(
                AnthropicMessagesResponse.self,
                from: data
            )

            #expect(response.content.count == 1)
            #expect(response.content[0].type == "text")
            #expect(response.stopReason == "end_turn")

            // No tool_use blocks
            let toolBlocks = response.content.filter { $0.type == "tool_use" }
            #expect(toolBlocks.isEmpty)
        }
    }

    // MARK: - GenerationResult Conversion Tests

    @Suite("GenerationResult Conversion")
    struct GenerationResultConversionTests {

        @Test("convertToGenerationResult extracts tool calls")
        func extractToolCalls() async throws {
            // Create a mock provider
            let provider = AnthropicProvider(apiKey: "sk-ant-test")

            // Create a mock response with tool_use
            let json = """
            {
                "id": "msg_tool",
                "type": "message",
                "role": "assistant",
                "content": [
                    {"type": "text", "text": "Let me check that."},
                    {"type": "tool_use", "id": "toolu_abc", "name": "calculator", "input": {"expression": "2+2"}}
                ],
                "model": "claude-sonnet-4-5-20250929",
                "stop_reason": "tool_use",
                "usage": {"input_tokens": 100, "output_tokens": 30}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }
            let response = try JSONDecoder().decode(AnthropicMessagesResponse.self, from: data)

            // Convert to GenerationResult
            let startTime = Date()
            let result = try await provider.convertToGenerationResult(response, startTime: startTime)

            // Verify tool calls are extracted
            #expect(result.hasToolCalls)
            #expect(result.toolCalls.count == 1)
            #expect(result.toolCalls[0].id == "toolu_abc")
            #expect(result.toolCalls[0].toolName == "calculator")
            #expect(result.finishReason == .toolCall)
        }

        @Test("convertToGenerationResult extracts multiple tool calls")
        func extractMultipleToolCalls() async throws {
            let provider = AnthropicProvider(apiKey: "sk-ant-test")

            let json = """
            {
                "id": "msg_multi",
                "type": "message",
                "role": "assistant",
                "content": [
                    {"type": "tool_use", "id": "toolu_1", "name": "weather", "input": {"city": "NYC"}},
                    {"type": "tool_use", "id": "toolu_2", "name": "stock", "input": {"symbol": "AAPL"}}
                ],
                "model": "claude-sonnet-4-5-20250929",
                "stop_reason": "tool_use",
                "usage": {"input_tokens": 100, "output_tokens": 50}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }
            let response = try JSONDecoder().decode(AnthropicMessagesResponse.self, from: data)

            let result = try await provider.convertToGenerationResult(response, startTime: Date())

            #expect(result.hasToolCalls)
            #expect(result.toolCalls.count == 2)
            #expect(result.toolCalls[0].toolName == "weather")
            #expect(result.toolCalls[1].toolName == "stock")
        }

        @Test("convertToGenerationResult preserves text with tool calls")
        func preserveTextWithToolCalls() async throws {
            let provider = AnthropicProvider(apiKey: "sk-ant-test")

            let json = """
            {
                "id": "msg_mixed",
                "type": "message",
                "role": "assistant",
                "content": [
                    {"type": "text", "text": "I'll help you with that calculation."},
                    {"type": "tool_use", "id": "toolu_calc", "name": "calculator", "input": {"a": 5, "b": 3}}
                ],
                "model": "claude-sonnet-4-5-20250929",
                "stop_reason": "tool_use",
                "usage": {"input_tokens": 100, "output_tokens": 40}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }
            let response = try JSONDecoder().decode(AnthropicMessagesResponse.self, from: data)

            let result = try await provider.convertToGenerationResult(response, startTime: Date())

            // Text should be preserved
            #expect(result.text == "I'll help you with that calculation.")

            // Tool calls should also be present
            #expect(result.hasToolCalls)
            #expect(result.toolCalls[0].toolName == "calculator")
        }

        @Test("convertToGenerationResult handles no tool calls")
        func handleNoToolCalls() async throws {
            let provider = AnthropicProvider(apiKey: "sk-ant-test")

            let json = """
            {
                "id": "msg_text",
                "type": "message",
                "role": "assistant",
                "content": [
                    {"type": "text", "text": "Just a simple response."}
                ],
                "model": "claude-sonnet-4-5-20250929",
                "stop_reason": "end_turn",
                "usage": {"input_tokens": 50, "output_tokens": 10}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }
            let response = try JSONDecoder().decode(AnthropicMessagesResponse.self, from: data)

            let result = try await provider.convertToGenerationResult(response, startTime: Date())

            #expect(!result.hasToolCalls)
            #expect(result.toolCalls.isEmpty)
            #expect(result.finishReason == .stop)
        }
    }

    // MARK: - Stop Reason Mapping Tests

    @Suite("Stop Reason Mapping")
    struct StopReasonMappingTests {

        @Test("tool_use stop reason maps to FinishReason.toolCall")
        func toolUseStopReasonMapsToToolCall() async throws {
            let provider = AnthropicProvider(apiKey: "sk-ant-test")

            let json = """
            {
                "id": "msg_stop",
                "type": "message",
                "role": "assistant",
                "content": [
                    {"type": "tool_use", "id": "toolu_x", "name": "test", "input": {}}
                ],
                "model": "claude-sonnet-4-5-20250929",
                "stop_reason": "tool_use",
                "usage": {"input_tokens": 10, "output_tokens": 5}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }
            let response = try JSONDecoder().decode(AnthropicMessagesResponse.self, from: data)

            let result = try await provider.convertToGenerationResult(response, startTime: Date())

            #expect(result.finishReason == .toolCall)
        }

        @Test("end_turn stop reason maps to FinishReason.stop")
        func endTurnStopReasonMapsToStop() async throws {
            let provider = AnthropicProvider(apiKey: "sk-ant-test")

            let json = """
            {
                "id": "msg_end",
                "type": "message",
                "role": "assistant",
                "content": [{"type": "text", "text": "Done."}],
                "model": "claude-sonnet-4-5-20250929",
                "stop_reason": "end_turn",
                "usage": {"input_tokens": 10, "output_tokens": 1}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }
            let response = try JSONDecoder().decode(AnthropicMessagesResponse.self, from: data)

            let result = try await provider.convertToGenerationResult(response, startTime: Date())

            #expect(result.finishReason == .stop)
        }
    }

    // MARK: - Tool Arguments Parsing Tests

    @Suite("Tool Arguments Parsing")
    struct ToolArgumentsParsingTests {

        @Test("Tool arguments are properly serialized to Data")
        func toolArgumentsSerializedToData() async throws {
            let provider = AnthropicProvider(apiKey: "sk-ant-test")

            let json = """
            {
                "id": "msg_args",
                "type": "message",
                "role": "assistant",
                "content": [
                    {
                        "type": "tool_use",
                        "id": "toolu_args",
                        "name": "search",
                        "input": {
                            "query": "swift programming",
                            "limit": 5,
                            "include_snippets": true
                        }
                    }
                ],
                "model": "claude-sonnet-4-5-20250929",
                "stop_reason": "tool_use",
                "usage": {"input_tokens": 50, "output_tokens": 20}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }
            let response = try JSONDecoder().decode(AnthropicMessagesResponse.self, from: data)

            let result = try await provider.convertToGenerationResult(response, startTime: Date())

            #expect(result.toolCalls.count == 1)

            let toolCall = result.toolCalls[0]
            let argsData = try toolCall.argumentsData()

            // Should be valid JSON data
            let argsDict = try JSONSerialization.jsonObject(with: argsData) as? [String: Any]
            #expect(argsDict?["query"] as? String == "swift programming")
            #expect(argsDict?["limit"] as? Int == 5)
            #expect(argsDict?["include_snippets"] as? Bool == true)
        }

        @Test("Tool arguments string representation works")
        func toolArgumentsStringRepresentation() async throws {
            let provider = AnthropicProvider(apiKey: "sk-ant-test")

            let json = """
            {
                "id": "msg_str",
                "type": "message",
                "role": "assistant",
                "content": [
                    {
                        "type": "tool_use",
                        "id": "toolu_str",
                        "name": "echo",
                        "input": {"message": "Hello World"}
                    }
                ],
                "model": "claude-sonnet-4-5-20250929",
                "stop_reason": "tool_use",
                "usage": {"input_tokens": 20, "output_tokens": 10}
            }
            """
            guard let data = json.data(using: .utf8) else {
                Issue.record("Failed to convert test JSON to Data")
                return
            }
            let response = try JSONDecoder().decode(AnthropicMessagesResponse.self, from: data)

            let result = try await provider.convertToGenerationResult(response, startTime: Date())

            let toolCall = result.toolCalls[0]
            let argsString = toolCall.argumentsString

            #expect(argsString.contains("Hello World"))
        }
    }

    // MARK: - Streaming Tool Use & MessageDelta Tests

    @Suite("Streaming MessageDelta and Tool Calls")
    struct StreamingMessageDeltaTests {

        @Test("Decode message_delta without input_tokens in usage")
        func decodeMessageDeltaWithoutInputTokens() async throws {
            let provider = AnthropicProvider(apiKey: "sk-ant-test")
            let json = """
            {
                "type": "message_delta",
                "delta": {
                    "stop_reason": "tool_use",
                    "stop_sequence": null
                },
                "usage": {
                    "output_tokens": 65
                }
            }
            """
            let event = try await provider.parseStreamEvent(from: Data(json.utf8))
            guard case .messageDelta(let delta) = event else {
                Issue.record("Expected message_delta event, got \(String(describing: event))")
                return
            }
            #expect(delta.delta.stopReason == "tool_use")
            #expect(delta.usage?.outputTokens == 65)
            #expect(delta.usage?.inputTokens == nil)
        }

        @Test("Decode message_delta with null input_tokens and omitted usage")
        func decodeMessageDeltaWithNullInputTokensAndOmittedUsage() async throws {
            let provider = AnthropicProvider(apiKey: "sk-ant-test")
            let nullInputJSON = """
            {
                "type": "message_delta",
                "delta": { "stop_reason": "end_turn", "stop_sequence": null },
                "usage": { "input_tokens": null, "output_tokens": 18 }
            }
            """
            let event1 = try await provider.parseStreamEvent(from: Data(nullInputJSON.utf8))
            guard case .messageDelta(let delta1) = event1 else {
                Issue.record("Expected message_delta event for null input_tokens")
                return
            }
            #expect(delta1.delta.stopReason == "end_turn")
            #expect(delta1.usage?.inputTokens == nil)
            #expect(delta1.usage?.outputTokens == 18)

            let omittedUsageJSON = """
            {
                "type": "message_delta",
                "delta": { "stop_reason": "max_tokens", "stop_sequence": null }
            }
            """
            let event2 = try await provider.parseStreamEvent(from: Data(omittedUsageJSON.utf8))
            guard case .messageDelta(let delta2) = event2 else {
                Issue.record("Expected message_delta event for omitted usage")
                return
            }
            #expect(delta2.delta.stopReason == "max_tokens")
            #expect(delta2.usage == nil)
        }

        @Test("Streaming tool_use emits completedToolCalls and carries message_start input_tokens")
        func streamingToolUseCarriesInputTokensFromMessageStart() async throws {
            let provider = AnthropicProvider(apiKey: "sk-ant-test")
            let ssePayloads = [
                #"{"type":"message_start","message":{"id":"msg_1","type":"message","role":"assistant","content":[],"model":"claude-sonnet-5","stop_reason":null,"stop_sequence":null,"usage":{"input_tokens":420,"cache_creation_input_tokens":0,"cache_read_input_tokens":0,"output_tokens":1}}}"#,
                #"{"type":"content_block_start","index":0,"content_block":{"type":"thinking","thinking":"","signature":""}}"#,
                #"{"type":"content_block_delta","index":0,"delta":{"type":"thinking_delta","thinking":"Check exile ontology entities."}}"#,
                #"{"type":"content_block_delta","index":0,"delta":{"type":"signature_delta","signature":"sig-1"}}"#,
                #"{"type":"content_block_stop","index":0}"#,
                #"{"type":"content_block_start","index":1,"content_block":{"type":"tool_use","id":"toolu_01lookup","name":"lingo_run_read_query","input":{}}}"#,
                #"{"type":"content_block_delta","index":1,"delta":{"type":"input_json_delta","partial_json":"{\"query\":"}}"#,
                #"{"type":"content_block_delta","index":1,"delta":{"type":"input_json_delta","partial_json":"\"match $x sub entity;\"}"}}"#,
                #"{"type":"content_block_stop","index":1}"#,
                #"{"type":"message_delta","delta":{"stop_reason":"tool_use","stop_sequence":null},"usage":{"output_tokens":65}}"#,
                #"{"type":"message_stop"}"#,
            ]

            var totalTokens = 0
            var activeToolCalls: [Int: (id: String, name: String, jsonBuffer: String)] = [:]
            var completedToolCalls: [Transcript.ToolCall] = []
            var activeThinkingBlocks: [Int: AnthropicThinkingBlockState] = [:]
            var inputTokensFromStart: Int?
            var chunks: [GenerationChunk] = []

            for payload in ssePayloads {
                let parsed = try await provider.parseStreamEvent(from: Data(payload.utf8))
                let event = try #require(parsed)
                if let chunk = try await provider.processStreamEvent(
                    event,
                    startTime: Date(),
                    totalTokens: &totalTokens,
                    activeToolCalls: &activeToolCalls,
                    completedToolCalls: &completedToolCalls,
                    activeThinkingBlocks: &activeThinkingBlocks,
                    inputTokensFromStart: &inputTokensFromStart
                ) {
                    chunks.append(chunk)
                }
            }

            let completion = try #require(chunks.last)
            #expect(completion.isComplete == true)
            #expect(completion.finishReason == .toolCall)
            #expect(completion.usage?.promptTokens == 420)
            #expect(completion.usage?.completionTokens == 65)
            let calls = try #require(completion.completedToolCalls)
            #expect(calls.count == 1)
            #expect(calls[0].id == "toolu_01lookup")
            #expect(calls[0].toolName == "lingo_run_read_query")
            #expect(calls[0].argumentsString.contains("match $x sub entity;"))
        }

        @Test("Streaming max_tokens stop without input_tokens surfaces .maxTokens finishReason")
        func streamingMaxTokensWithoutInputTokens() async throws {
            let provider = AnthropicProvider(apiKey: "sk-ant-test")
            let ssePayloads = [
                #"{"type":"message_start","message":{"id":"msg_2","type":"message","role":"assistant","content":[],"model":"claude-sonnet-5","stop_reason":null,"stop_sequence":null,"usage":{"input_tokens":310,"output_tokens":1}}}"#,
                #"{"type":"content_block_start","index":0,"content_block":{"type":"thinking","thinking":"","signature":""}}"#,
                #"{"type":"content_block_delta","index":0,"delta":{"type":"thinking_delta","thinking":"Long thought..."}}"#,
                #"{"type":"content_block_stop","index":0}"#,
                #"{"type":"message_delta","delta":{"stop_reason":"max_tokens","stop_sequence":null},"usage":{"output_tokens":1024}}"#,
                #"{"type":"message_stop"}"#,
            ]

            var totalTokens = 0
            var activeToolCalls: [Int: (id: String, name: String, jsonBuffer: String)] = [:]
            var completedToolCalls: [Transcript.ToolCall] = []
            var activeThinkingBlocks: [Int: AnthropicThinkingBlockState] = [:]
            var inputTokensFromStart: Int?
            var chunks: [GenerationChunk] = []

            for payload in ssePayloads {
                let parsed = try await provider.parseStreamEvent(from: Data(payload.utf8))
                let event = try #require(parsed)
                if let chunk = try await provider.processStreamEvent(
                    event,
                    startTime: Date(),
                    totalTokens: &totalTokens,
                    activeToolCalls: &activeToolCalls,
                    completedToolCalls: &completedToolCalls,
                    activeThinkingBlocks: &activeThinkingBlocks,
                    inputTokensFromStart: &inputTokensFromStart
                ) {
                    chunks.append(chunk)
                }
            }

            let completion = try #require(chunks.last)
            #expect(completion.isComplete == true)
            #expect(completion.finishReason == .maxTokens)
            #expect(completion.usage?.promptTokens == 310)
            #expect(completion.usage?.completionTokens == 1024)
            #expect(completion.completedToolCalls == nil)
        }
    }
}

#endif // CONDUIT_TRAIT_ANTHROPIC
