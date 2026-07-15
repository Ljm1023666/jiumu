import SwiftUI

// MARK: - 回发现

struct LoopDiscoverView: View {
    @Environment(AppSession.self) private var session
    @State private var intent = ""
    @State private var isSearching = false
    @State private var showHumanDraft = false
    @State private var feedbackTrigger = 0
    @State private var offerings: [LoopRecommendationDTO] = []
    @State private var humanFallback: HumanFallbackDTO?
    @State private var searchError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("你想完成什么？")
                        .font(.largeTitle.bold())
                    Text("描述期望结果，九木会匹配可直接调用的地回。天回不对人开放搜索。")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .entrance(delay: 0.02)

                VStack(spacing: 14) {
                    TextField("例如：附近充电宝租借、文档格式转换", text: $intent, axis: .vertical)
                        .lineLimit(3...5)
                        .font(.title3)
                        .padding(18)
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.45), lineWidth: 0.5)
                        }
                        .shadow(color: AppTheme.primary.opacity(0.08), radius: 22, y: 10)

                    Button {
                        Task { await searchLoops() }
                        feedbackTrigger += 1
                    } label: {
                        Label(isSearching ? "正在寻找地回…" : "寻找可用地回", systemImage: isSearching ? "hourglass" : "arrow.right")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 54)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.roundedRectangle(radius: 14))
                    .disabled(isSearching || intent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .sensoryFeedback(.impact(weight: .medium), trigger: feedbackTrigger)
                }
                .entrance(delay: 0.08)

                if let searchError {
                    Text(searchError)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if !offerings.isEmpty || humanFallback != nil {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(offerings.isEmpty ? "暂无可直接运行的地回" : "找到 \(offerings.count) 条地回")
                                .font(.title2.bold())
                            Text("你提交内容，接口会直接返回结果。")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        ForEach(offerings) { item in
                            NavigationLink {
                                EarthLoopDetailView(offeringId: item.id, title: item.title, summary: item.summary)
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: "rectangle.connected.to.line.below")
                                        .font(.title3)
                                        .foregroundStyle(AppTheme.secondary)
                                        .frame(width: 44, height: 44)
                                        .background(AppTheme.secondary.opacity(0.12), in: Circle())
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.title)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        Text(item.summary ?? item.definitionName ?? "地回")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.footnote.bold())
                                        .foregroundStyle(.tertiary)
                                }
                                .padding(.vertical, 6)
                            }
                        }
                    }
                    .entrance(delay: 0.16)
                }

                if humanFallback != nil {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("改由人协作完成", systemImage: "person.crop.circle.badge.plus")
                            .font(.headline)
                        Text(humanFallback?.description ?? "没有合格地回时，可确认后进入需求发布，不会静默发单。")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Button("确认人回草稿") { showHumanDraft = true }
                            .buttonStyle(.bordered)
                    }
                    .padding(16)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .padding(16)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("地回")
        .sheet(isPresented: $showHumanDraft) {
            CreateDemandView(
                initialTitle: humanFallback?.title ?? intent,
                initialOutcome: humanFallback?.description ?? intent
            )
            .environment(session)
        }
    }

    private func searchLoops() async {
        isSearching = true
        searchError = nil
        defer { isSearching = false }
        do {
            let result = try await session.loopService.recommendEarth(query: intent)
            offerings = result.items
            humanFallback = result.humanFallback
            if result.items.isEmpty && result.humanFallback == nil {
                searchError = "没有匹配到地回，可调整描述后再试，或改发人回需求"
            }
        } catch {
            searchError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}


// MARK: - 地回详情

struct EarthLoopDetailView: View {
    var offeringId: String? = nil
    var title: String = "地回"
    var summary: String? = nil
    @Environment(AppSession.self) private var session
    @State private var showHumanDraft = false
    @State private var isRunning = false
    @State private var runError: String?
    @State private var activeRunId: String?
    @State private var showRunDetail = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                VStack(spacing: 22) {
                    InterfaceBridgeMark()
                    VStack(spacing: 8) {
                        Label("地回 · 人与接口", systemImage: "circle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.secondary)
                        Text(title)
                            .font(.title.bold())
                            .multilineTextAlignment(.center)
                        Text(summary ?? "确认后将调用云端接口，并返回可验证的结果。")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .background {
                    LoopHeroBackdrop(primary: AppTheme.secondary, secondary: AppTheme.primary)
                }
                .entrance(delay: 0.02)

                Divider()

                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("一端是你，一端是可调用接口。")
                            .font(.title2.bold())
                        Text("提交输入后，接口直接交付输出。中间若有系统间验证，那是地回内部子回，不是可搜索的天回服务。")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    .entrance(delay: 0.10)

                    FlowSection(title: "运行前确认", tint: AppTheme.secondary, steps: [
                        .init("核对标题与说明是否符合你的目标"),
                        .init("确认运行会调用云端接口"),
                        .init("运行结束后可在「我的回」查看状态")
                    ])
                    .entrance(delay: 0.18)

                    if let runError {
                        Text(runError)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.error)
                    }
                }
                .padding(20)
            }
            .padding(.bottom, 120)
        }
        .background(Color(uiColor: .systemBackground).ignoresSafeArea())
        .navigationTitle("地回详情")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showRunDetail) {
            if let activeRunId {
                LoopRunDetailView(runId: activeRunId)
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button {
                    Task { await runEarthLoop() }
                } label: {
                    PrimaryActionLabel(
                        isRunning ? "正在运行…" : "确认运行",
                        systemImage: isRunning ? "hourglass" : "play.fill"
                    )
                }
                .disabled(isRunning || offeringId == nil)
                Button("改用人回需求") { showHumanDraft = true }
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 46)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .background(.regularMaterial)
        }
        .sheet(isPresented: $showHumanDraft) {
            CreateDemandView(initialTitle: title, initialOutcome: summary ?? "")
                .environment(session)
        }
    }

    private func runEarthLoop() async {
        guard let offeringId else {
            runError = "缺少地回标识，无法运行"
            return
        }
        isRunning = true
        runError = nil
        defer { isRunning = false }
        do {
            let result = try await session.loopService.runOffering(id: offeringId)
            if let runId = result.runId, !runId.isEmpty {
                activeRunId = runId
                showRunDetail = true
            } else {
                runError = result.status.map { "已提交（\($0)），可稍后在「我的回」查看" }
                    ?? "已提交运行，可在「我的回」查看"
            }
        } catch {
            runError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

// MARK: - 运行详情

struct LoopRunDetailView: View {
    var runId: String
    @Environment(AppSession.self) private var session
    @State private var detail: LoopRunDetailDTO?
    @State private var loadError: String?
    @State private var isLoading = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if isLoading && detail == nil {
                    ProgressView("加载运行状态…")
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                } else if let loadError, detail == nil {
                    ContentUnavailableView("无法加载", systemImage: "wifi.exclamationmark", description: Text(loadError))
                } else if let detail {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(detail.id)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                        Text(detail.offering?.title ?? detail.definition?.name ?? "地回运行")
                            .font(.title.bold())
                        Label(statusLabel(detail.status), systemImage: "circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.primary)
                        if let summary = detail.offering?.summary ?? detail.definition?.description {
                            Text(summary)
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.secondary.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle("状态", color: AppTheme.secondary)
                        infoRow("类型", detail.loopKind.uppercased() == "EARTH" ? "地回" : detail.loopKind)
                        infoRow("开始", detail.startedAt ?? "—")
                        infoRow("完成", detail.completedAt ?? "进行中")
                    }
                }
            }
            .padding(20)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("运行详情")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            detail = try await session.loopService.getRun(id: runId)
            loadError = nil
        } catch {
            loadError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func statusLabel(_ status: String) -> String {
        switch status.uppercased() {
        case "SUCCEEDED", "SUCCESS", "COMPLETED": return "已完成"
        case "FAILED", "ERROR": return "失败"
        case "RUNNING", "IN_PROGRESS": return "执行中"
        case "PENDING": return "等待中"
        default: return status
        }
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .padding(.vertical, 4)
    }
}

// MARK: - 我的回

struct MyLoopsView: View {
    @Environment(AppSession.self) private var session
    @State private var items: [MyLoopItemDTO] = []
    @State private var isLoading = false
    @State private var loadError: String?

    var body: some View {
        Group {
            if isLoading && items.isEmpty {
                ProgressView("加载我的地回…")
            } else if let loadError, items.isEmpty {
                ContentUnavailableView("无法加载", systemImage: "wifi.exclamationmark", description: Text(loadError))
            } else if items.isEmpty {
                ContentUnavailableView(
                    "还没有地回运行",
                    systemImage: "arrow.triangle.2.circlepath",
                    description: Text("在发现页寻找可用地回并确认运行后，记录会出现在这里。")
                )
            } else {
                List(items) { item in
                    NavigationLink {
                        LoopRunDetailView(runId: item.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.offering?.title ?? item.definition?.name ?? "地回运行")
                                .font(.headline)
                            Text(item.status)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            if let started = item.startedAt {
                                Text(started)
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("我的回")
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await session.loopService.myRuns(kind: "EARTH")
            items = result.items.filter { $0.kind.uppercased() == "EARTH" }
            loadError = nil
        } catch {
            do {
                let result = try await session.loopService.myRuns()
                items = result.items.filter { $0.kind.uppercased() == "EARTH" }
                loadError = nil
            } catch {
                loadError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }
}

// MARK: - Shared components

/// 地回关系图：表达“人 ↔ 接口”，不表示运行进度。
private struct InterfaceBridgeMark: View {
    var compact = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var connected = false

    var body: some View {
        HStack(spacing: compact ? 7 : 12) {
            Image(systemName: "person.fill")
                .frame(width: compact ? 26 : 42, height: compact ? 26 : 42)
                .background(AppTheme.secondary.opacity(0.14), in: Circle())

            HStack(spacing: 3) {
                Circle().frame(width: compact ? 3 : 4)
                Capsule().frame(width: compact ? 18 : 34, height: compact ? 2 : 3)
                Image(systemName: "arrow.right")
                    .font(compact ? .caption2.bold() : .caption.bold())
            }
            .foregroundStyle(AppTheme.secondary)
            .scaleEffect(x: connected ? 1 : 0.15, anchor: .leading)

            Image(systemName: "server.rack")
                .frame(width: compact ? 26 : 42, height: compact ? 26 : 42)
                .background(AppTheme.secondary.opacity(0.14), in: Circle())
        }
        .font(compact ? .caption : .title3)
        .foregroundStyle(AppTheme.secondary)
        .padding(compact ? 8 : 18)
        .background(.thinMaterial, in: Capsule())
        .onAppear {
            if reduceMotion { connected = true }
            else { withAnimation(.spring(response: 0.65, dampingFraction: 0.82).delay(0.15)) { connected = true } }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("地回关系：人连接接口")
    }
}

private struct FlowStep {
    let title: String
    var detail: String? = nil
    var tint: Color? = nil
    var pending = false
    init(_ title: String, detail: String? = nil, tint: Color? = nil, pending: Bool = false) {
        self.title = title
        self.detail = detail
        self.tint = tint
        self.pending = pending
    }
}

private struct FlowSection: View {
    let title: String
    let tint: Color
    let steps: [FlowStep]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SectionTitle(title, color: tint)
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 0) {
                        Circle()
                            .fill(step.pending ? Color(uiColor: .systemBackground) : (step.tint ?? tint))
                            .overlay(Circle().stroke(step.tint ?? tint, lineWidth: step.pending ? 2 : 0))
                            .frame(width: 12, height: 12)
                        if index < steps.count - 1 {
                            Rectangle().fill((step.tint ?? tint).opacity(0.25)).frame(width: 1, height: 36)
                        }
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(step.title).font(.body.weight(.medium)).foregroundStyle(step.pending ? .secondary : .primary)
                        if let detail = step.detail {
                            Text(detail).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                }
                .opacity(revealed ? 1 : 0)
                .offset(x: revealed || reduceMotion ? 0 : -10)
                .animation(
                    reduceMotion ? nil : .spring(response: 0.52, dampingFraction: 0.84).delay(Double(index) * 0.075),
                    value: revealed
                )
            }
        }
        .onAppear { revealed = true }
    }
}

private struct SectionTitle: View {
    let title: String
    let color: Color
    init(_ title: String, color: Color) { self.title = title; self.color = color }
    var body: some View {
        HStack(spacing: 8) {
            Capsule().fill(color).frame(width: 20, height: 4)
            Text(title).font(.headline)
        }
    }
}

private struct PrimaryActionLabel: View {
    let title: String
    let systemImage: String
    init(_ title: String, systemImage: String) { self.title = title; self.systemImage = systemImage }
    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(AppTheme.primary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct LoopHeroBackdrop: View {
    let primary: Color
    let secondary: Color

    var body: some View {
        ZStack {
            Ellipse()
                .fill(primary.opacity(0.13))
                .frame(width: 260, height: 170)
                .blur(radius: 42)
                .offset(x: -70, y: -26)
            Circle()
                .fill(secondary.opacity(0.10))
                .frame(width: 180, height: 180)
                .blur(radius: 46)
                .offset(x: 100, y: 32)
        }
        .accessibilityHidden(true)
    }
}

private struct EntranceModifier: ViewModifier {
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = false

    func body(content: Content) -> some View {
        content
            .opacity(visible ? 1 : 0)
            .offset(y: visible || reduceMotion ? 0 : 14)
            .scaleEffect(visible || reduceMotion ? 1 : 0.985, anchor: .top)
            .onAppear {
                if reduceMotion {
                    visible = true
                } else {
                    withAnimation(.spring(response: 0.62, dampingFraction: 0.86).delay(delay)) {
                        visible = true
                    }
                }
            }
    }
}

private extension View {
    func entrance(delay: Double = 0) -> some View {
        modifier(EntranceModifier(delay: delay))
    }
}
