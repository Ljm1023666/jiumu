import SwiftUI

struct DemandDetailView: View {
    let demand: Demand
    @Environment(AppSession.self) private var session
    @State private var showApplySheet = false
    @State private var applyMessage: String?
    @State private var applyError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                outcomeCard
                priceCard
                infoCard
                publisherCard
            }
            .padding(.horizontal, AppTheme.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 120)
        }
        .background(AppTheme.groupedBackground.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 16) {
                    Button {} label: { Image(systemName: "square.and.arrow.up") }
                    Button {} label: { Image(systemName: "ellipsis") }
                }
                .foregroundStyle(AppTheme.primary)
            }
        }
        .safeAreaInset(edge: .bottom) {
            bottomBar
        }
        .sheet(isPresented: $showApplySheet) {
            ApplyDemandSheet { reason in
                Task { await submitApply(reason) }
            }
            .presentationDetents([.medium])
        }
        .alert("请求接单", isPresented: Binding(
            get: { applyMessage != nil || applyError != nil },
            set: {
                if !$0 {
                    applyMessage = nil
                    applyError = nil
                }
            }
        )) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(applyMessage ?? applyError ?? "")
        }
    }

    private func submitApply(_ reason: String) async {
        do {
            try await session.demandService.requestApply(id: demand.id, message: reason)
            applyMessage = "已提交请求接单，可等待发布者沟通"
        } catch {
            // 兼容旧申请接口
            do {
                try await session.demandService.apply(id: demand.id, message: reason)
                applyMessage = "已提交申请"
            } catch {
                applyError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Circle()
                    .fill(AppTheme.openStatus)
                    .frame(width: 6, height: 6)
                Text("公开中")
                    .font(.caption)
                    .foregroundStyle(AppTheme.openStatus)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(AppTheme.openStatus.opacity(0.12))
            .clipShape(Capsule())

            Text(demand.title)
                .font(.title.bold())
                .foregroundStyle(AppTheme.onSurface)

            Label("\(demand.publisher.name) · 信用分 \(demand.publisher.creditScore)", systemImage: "person.fill")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)

            HStack(spacing: 8) {
                Image(systemName: "clock")
                Text("公开剩余 \(demand.countdownText)")
                    .font(.subheadline.weight(.medium))
            }
            .foregroundStyle(AppTheme.countdownForeground)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(AppTheme.countdownBackground)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous))
        }
    }

    private var outcomeCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label("期望效果", systemImage: "checkmark.seal.fill")
                .font(.headline)
                .foregroundStyle(AppTheme.onSurface)
                .padding(16)

            Divider().padding(.leading, 16)

            Text(demand.expectedOutcome)
                .font(.body)
                .foregroundStyle(AppTheme.onSurface)
                .padding(16)
        }
        .jiumuCard()
    }

    private var priceCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("报价与时限")
                .font(.headline)
                .padding(16)

            row("期望报价", demand.expectedPrice?.currencyText ?? "—")
            Divider().padding(.leading, 16)
            row("最低报价限额", demand.minPrice.currencyText)
            Divider().padding(.leading, 16)
            row("完成时限", demand.deadlineText, valueColor: AppTheme.error)
        }
        .jiumuCard()
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("服务信息")
                .font(.headline)

            HStack(spacing: 8) {
                ForEach(demand.tags, id: \.self) { tag in
                    Text(tag)
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color(uiColor: .tertiarySystemFill))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }

            HStack {
                Label(demand.distanceText + " · 位置已模糊", systemImage: "location.fill")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryLabel)
                Spacer()
                Image(systemName: "hand.raised.fill")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryLabel)
            }
        }
        .padding(16)
        .jiumuCard()
    }

    private var publisherCard: some View {
        HStack {
            Circle()
                .fill(AppTheme.primary.opacity(0.15))
                .frame(width: 48, height: 48)
                .overlay {
                    Text(String(demand.publisher.name.prefix(1)))
                        .font(.headline)
                        .foregroundStyle(AppTheme.primary)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(demand.publisher.name)
                    .font(.headline)
                Label("信用分 \(demand.publisher.creditScore)", systemImage: "checkmark.shield.fill")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryLabel)
            }

            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(AppTheme.secondaryLabel)
        }
        .padding(16)
        .jiumuCard()
    }

    private var bottomBar: some View {
        VStack(spacing: 8) {
            Button {
                showApplySheet = true
            } label: {
                Text("请求接单")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(AppTheme.primary)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.buttonRadius, style: .continuous))
            }

            Text("提交后可与发布者沟通，不代表已经正式接单")
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryLabel)
        }
        .padding(.horizontal, AppTheme.horizontalPadding)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
    }

    private func row(_ title: String, _ value: String, valueColor: Color = AppTheme.onSurface) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(AppTheme.secondaryLabel)
            Spacer()
            Text(value)
                .fontWeight(.medium)
                .foregroundStyle(valueColor)
        }
        .font(.body)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

private struct ApplyDemandSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var reason = ""
    var onSubmit: (String) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("说明你能解决这个需求的原因", text: $reason, axis: .vertical)
                        .lineLimit(4...8)
                } footer: {
                    Text("请求接单不等于正式接单。双方各发一条消息后，5 分钟沟通计时才会开始。")
                }
            }
            .navigationTitle("请求接单")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("提交请求") {
                        onSubmit(reason.trimmingCharacters(in: .whitespacesAndNewlines))
                        dismiss()
                    }
                    .disabled(reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        DemandDetailView(demand: MockData.demands[0])
    }
}
