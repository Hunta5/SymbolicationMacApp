import SwiftUI

struct SymbolicatedOutputView: View {
    let report: CrashReport

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                // Crash metadata
                metadataSection

                Divider()

                // Threads
                ForEach(report.threads) { thread in
                    threadSection(thread)
                }
            }
            .padding()
        }
        .textSelection(.enabled)
    }

    // MARK: - Metadata

    private var metadataSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Process:")
                    .fontWeight(.semibold)
                Text(report.processName)
            }
            .font(.system(.body, design: .monospaced))

            if let bundle = report.bundleIdentifier {
                HStack {
                    Text("Bundle ID:")
                        .fontWeight(.semibold)
                    Text(bundle)
                }
                .font(.system(.body, design: .monospaced))
            }

            if let os = report.osVersion {
                HStack {
                    Text("OS Version:")
                        .fontWeight(.semibold)
                    Text(os)
                }
                .font(.system(.body, design: .monospaced))
            }

            if let device = report.deviceModel {
                HStack {
                    Text("Device:")
                        .fontWeight(.semibold)
                    Text(device)
                }
                .font(.system(.body, design: .monospaced))
            }

            if let exc = report.exceptionType {
                HStack {
                    Text("Exception:")
                        .fontWeight(.semibold)
                    Text(exc)
                        .foregroundStyle(.red)
                }
                .font(.system(.body, design: .monospaced))
            }

            if let code = report.exceptionCode {
                HStack {
                    Text("Code:")
                        .fontWeight(.semibold)
                    Text(code)
                        .foregroundStyle(.red)
                }
                .font(.system(.body, design: .monospaced))
            }
        }
    }

    // MARK: - Thread Section

    private func threadSection(_ thread: CrashThread) -> some View {
        DisclosureGroup(isExpanded: .constant(thread.crashed || report.threads.count <= 3)) {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(thread.frames) { frame in
                    frameRow(frame, crashed: thread.crashed)
                }
            }
        } label: {
            HStack {
                Text("Thread \(thread.threadIndex)")
                    .fontWeight(.semibold)

                if let name = thread.name {
                    Text("- \(name)")
                        .foregroundStyle(.secondary)
                }

                if thread.crashed {
                    Text("CRASHED")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.red, in: RoundedRectangle(cornerRadius: 4))
                }
            }
            .font(.system(.body, design: .monospaced))
        }
    }

    // MARK: - Frame Row

    private func frameRow(_ frame: CrashFrame, crashed: Bool) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(String(format: "%-3d", frame.frameIndex))
                .foregroundStyle(.secondary)
                .frame(width: 30, alignment: .trailing)

            Text(frame.binaryName)
                .foregroundStyle(.blue)
                .frame(width: 160, alignment: .leading)
                .lineLimit(1)

            if let sym = frame.symbolicated {
                Text(sym)
                    .foregroundStyle(crashed ? .primary : .secondary)
            } else {
                Text("\(frame.address)")
                    .foregroundStyle(.orange)
                +
                Text(" (\(frame.loadAddress) + \(frame.offset ?? "?"))")
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .font(.system(.caption, design: .monospaced))
        .padding(.vertical, 1)
    }
}
