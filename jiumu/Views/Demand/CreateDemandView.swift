import SwiftUI

struct CreateDemandView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSession.self) private var session

    var initialTitle: String = ""
    var initialOutcome: String = ""

    @State private var title = ""
    @State private var expectedOutcome = ""
    @State private var minPrice = "200"
    @State private var expectedPrice = ""
    @State private var timeLimitMinutes = 180
    @State private var applicantLimit = 10
    @State private var tags = ["电脑维修", "上门服务"]
    @State private var useAITags = true
    @State private var allowNearby = true
    @State private var certifiedOnly = false
    @State private var showOutcomeError = false
    @State private var isPublishing = false
    @State private var publishError: String?
    @State private var publishIdempotencyKey = UUID().uuidString

    private var canPublish: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !expectedOutcome.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !isPublishing
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    section("需求信息") {
                        VStack(spacing: 0) {
                            TextField("需求标题（例如：电脑清灰维护）", text: $title)
                                .padding(16)
                            Divider().padding(.leading, 16)
                            ZStack(alignment: .topLeading) {
                                if expectedOutcome.isEmpty {
                                    Text("期望效果")
                                        .foregroundStyle(AppTheme.secondaryLabel.opacity(0.6))
                                        .padding(.horizontal, 16)
                                        .padding(.top, 16)
                                }
                                TextEditor(text: $expectedOutcome)
                                    .frame(minHeight: 120)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                            }
                            if showOutcomeError {
                                Text("请填写期望效果")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.error)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 16)
                                    .padding(.bottom, 10)
                            }
                        }
                        .jiumuCard()
                    }

                    section("报价") {
                        VStack(spacing: 0) {
                            moneyRow("最低保障金额", text: $minPrice, placeholder: "0.00")
                            Divider().padding(.leading, 16)
                            moneyRow("预计成交金额", text: $expectedPrice, placeholder: "可选")
                        }
                        .jiumuCard()
                    }

                    section("时间与人数") {
                        VStack(spacing: 0) {
                            Picker("完成时限", selection: $timeLimitMinutes) {
                                Text("1 小时").tag(60)
                                Text("3 小时").tag(180)
                                Text("今天内").tag(720)
                                Text("24 小时").tag(1_440)
                                Text("3 天").tag(4_320)
                            }
                            .padding(16)

                            Divider().padding(.leading, 16)

                            HStack {
                                Text("申请者上限")
                                Spacer()
                                Stepper(value: $applicantLimit, in: 1...50) {
                                    Text("\(applicantLimit)")
                                        .frame(minWidth: 28)
                                }
                            }
                            .padding(16)
                        }
                        .jiumuCard()
                    }

                    section("标签") {
                        VStack(alignment: .leading, spacing: 16) {
                            FlowTags(tags: tags) { tag in
                                tags.removeAll { $0 == tag }
                            }

                            Divider()

                            Toggle(isOn: $useAITags) {
                                Label("采用 AI 推荐标签", systemImage: "sparkles")
                            }
                            .tint(AppTheme.primary)
                        }
                        .padding(16)
                        .jiumuCard()
                    }

                    section("位置与资格") {
                        VStack(spacing: 0) {
                            Toggle(isOn: $allowNearby) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("允许附近的人发现")
                                    Text("开启后按线下服务发布；定位授权与模糊距离将在需要时单独确认")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.secondaryLabel)
                                }
                            }
                            .tint(AppTheme.primary)
                            .padding(16)

                            Divider().padding(.leading, 16)

                            Toggle("仅认证服务者可申请", isOn: $certifiedOnly)
                                .tint(AppTheme.primary)
                                .padding(16)
                        }
                        .jiumuCard()
                    }

                    Color.clear.frame(height: 100)
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.top, 16)
            }
            .background(AppTheme.groupedBackground.ignoresSafeArea())
            .navigationTitle("发布需求")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if title.isEmpty, !initialTitle.isEmpty { title = initialTitle }
                if expectedOutcome.isEmpty, !initialOutcome.isEmpty { expectedOutcome = initialOutcome }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("发布") { Task { await attemptPublish() } }
                        .disabled(!canPublish)
                        .foregroundStyle(canPublish ? AppTheme.primary : AppTheme.secondaryLabel)
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Image(systemName: "lock.fill")
                        Text("发布时需将最低保障 \(minPrice.isEmpty ? "0 点" : "\(minPrice) 点") 预付至平台托管")
                    }
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryLabel)

                    Button {
                        Task { await attemptPublish() }
                    } label: {
                        Group {
                            if isPublishing {
                                ProgressView().tint(.white)
                            } else {
                                Text("确认并发布")
                            }
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(canPublish ? AppTheme.primary : AppTheme.primary.opacity(0.4))
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.buttonRadius, style: .continuous))
                    }
                    .disabled(!canPublish)
                }
                .padding(.horizontal, AppTheme.horizontalPadding)
                .padding(.top, 12)
                .padding(.bottom, 8)
                .background(.ultraThinMaterial)
            }
            .alert("发布失败", isPresented: Binding(
                get: { publishError != nil },
                set: { if !$0 { publishError = nil } }
            )) {
                Button("确定", role: .cancel) {}
            } message: {
                Text(publishError ?? "")
            }
        }
        .tint(AppTheme.primary)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryLabel)
                .padding(.leading, 16)
            content()
        }
    }

    private func moneyRow(_ title: String, text: Binding<String>, placeholder: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text("点")
                .foregroundStyle(AppTheme.secondaryLabel)
            TextField(placeholder, text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
        }
        .padding(16)
    }

    private func attemptPublish() async {
        showOutcomeError = expectedOutcome.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        guard canPublish else { return }
        guard let price = Decimal(string: minPrice), price > 0 else {
            publishError = "请填写有效的最低保障金额"
            return
        }
        isPublishing = true
        defer { isPublishing = false }
        do {
            _ = try await session.demandService.createDemand(
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                description: expectedOutcome.trimmingCharacters(in: .whitespacesAndNewlines),
                expectedOutcome: expectedOutcome.trimmingCharacters(in: .whitespacesAndNewlines),
                minPrice: price,
                expectedPrice: expectedPrice.isEmpty ? nil : Decimal(string: expectedPrice),
                category: tags.first ?? "日常服务",
                serviceType: allowNearby ? "OFFLINE" : "ONLINE",
                maxApplicants: applicantLimit,
                isCertifiedOnly: certifiedOnly,
                tags: tags,
                timeLimitMinutes: timeLimitMinutes,
                idempotencyKey: publishIdempotencyKey
            )
            publishIdempotencyKey = UUID().uuidString
            dismiss()
        } catch {
            publishError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

private struct FlowTags: View {
    let tags: [String]
    var onRemove: (String) -> Void

    var body: some View {
        FlexibleTagLayout {
            ForEach(tags, id: \.self) { tag in
                HStack(spacing: 4) {
                    Text(tag)
                        .font(.subheadline)
                    Button {
                        onRemove(tag)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption2)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color(uiColor: .tertiarySystemFill))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            Label("添加标签", systemImage: "plus")
                .font(.subheadline)
                .foregroundStyle(AppTheme.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(AppTheme.outlineVariant, style: StrokeStyle(lineWidth: 1, dash: [4]))
                }
        }
    }
}

/// Simple wrapping layout for tags.
private struct FlexibleTagLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 300
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + 8
                rowHeight = 0
            }
            rowHeight = max(rowHeight, size.height)
            x += size.width + 8
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + 8
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            rowHeight = max(rowHeight, size.height)
            x += size.width + 8
        }
    }
}

#Preview {
    CreateDemandView()
}
