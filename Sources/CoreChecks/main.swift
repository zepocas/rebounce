import Foundation

await run(AfconvertArgsTests.self, "testWav24WithRateAndMono") { $0.testWav24WithRateAndMono() }
await run(AfconvertArgsTests.self, "testHighSampleRates") { $0.testHighSampleRates() }
await run(AfconvertArgsTests.self, "testAiff16KeepsOriginal") { $0.testAiff16KeepsOriginal() }
await run(AfconvertArgsTests.self, "testAacSetsBitrate") { $0.testAacSetsBitrate() }
await run(AfconvertArgsTests.self, "testRejectsMp3OutputAndOgg") { $0.testRejectsMp3OutputAndOgg() }
await run(FfmpegArgsTests.self, "testMp3Stereo") { $0.testMp3Stereo() }
await run(FfmpegArgsTests.self, "testDisplayStringQuotesSpaces") { $0.testDisplayStringQuotesSpaces() }
await run(RoutingTests.self, "testAfconvertPreferredWhenSupported") { $0.testAfconvertPreferredWhenSupported() }
await run(RoutingTests.self, "testOggAndMp3FallBackToFfmpeg") { $0.testOggAndMp3FallBackToFfmpeg() }
await run(RoutingTests.self, "testMissingFfmpegYieldsNilAndHidesMp3") { $0.testMissingFfmpegYieldsNilAndHidesMp3() }
await run(RoutingTests.self, "testExplicitFfmpegPreference") { $0.testExplicitFfmpegPreference() }
await run(RoutingTests.self, "testDetectorChecksHomebrewBeforePath") { $0.testDetectorChecksHomebrewBeforePath() }
await run(ProbeTests.self, "testParsesAfinfo") { $0.testParsesAfinfo() }
await run(ProbeTests.self, "testParsesFfprobe") { $0.testParsesFfprobe() }
await run(NamingTests.self, "testCollisionsAndParallelReservations") { await $0.testCollisionsAndParallelReservations() }
await run(NamingTests.self, "testCustomDirectory") { await $0.testCustomDirectory() }
await run(IntegrationTests.self, "testBatchConvertsSineToMonoWav") { try await $0.testBatchConvertsSineToMonoWav() }
await run(IntegrationTests.self, "testFailureSurfacesStderrAndLeavesNoPartial") { try await $0.testFailureSurfacesStderrAndLeavesNoPartial() }
await run(ScannerTests.self, "testRecursesSkipsHiddenAndNonAudio") { try $0.testRecursesSkipsHiddenAndNonAudio() }
await run(ScannerTests.self, "testDefaultsTo48kWav24") { $0.testDefaultsTo48kWav24() }

print(failureCount == 0 ? "\nall checks passed" : "\n\(failureCount) failure(s)")
exit(failureCount == 0 ? 0 : 1)
