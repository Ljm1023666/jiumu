import SwiftUI

struct OrderDetailView: View {
    @Environment(AppSession.self) private var session
    @State private var order: Order
    @State private var showSettlement = false
    @State private var showRejectSheet = false
    @State private var isActing = false
    @State private var actionMessage: String?

    init(order: Order) {
        _order = State(initialValue: order)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                stageProgress

                demandSection
                providerSection
                fulfillmentSection
                if order.stage == .waitingReview {
                    acceptanceSection
                }
                settlementSection

                Text("平台会自动完成计算和结算，你无需手动计算")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryLabel)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
            }
            .padding(.horizontal, AppTheme.horizontalPadding)
            .padding(.vertical, 16)
        }
        .background(AppTheme.groupedBackground.ignoresSafeArea())
        .navigationTitle("订单详情")
        .navigationBarTitleDisplayMode(.inline)
        .alert("订单", isPresented: Binding(
            get: { actionMessage != nil },
            set: { if !$0 { actionMessage = nil } }
        )) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(actionMessage ?? "")
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {} label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(AppTheme.primary)
                }
            }
        }
        .sheet(isPresented: $showRejectSheet) {
            RejectEvidenceSheet(orderId: order.id) { message in
                if message.contains("争议") || message.isEmpty == false {
                    // 若成功会进入争议态；失败消息也展示
                    if !message.contains("失败") && !message.contains("错误") && !message.contains("未登录") {
                        order.stage = .disputed
                    }
                    actionMessage = message.isEmpty ? "已提交争议" : message
                }
            }
            .presentationDetents([.medium, .large])
        }
    }

    private var stageProgress: some View {
        HStack(alignment: .top) {
            ForEach(Order.Stage.allCases, id: \.rawValue) { stage in
                VStack(spacing: 6) {
                    ZStack {
                        if stage.rawValue < order.stage.rawValue {
                            Circle()
                                .fill(AppTheme.primary)
                                .frame(width: 24, height: 24)
                                .overlay {
                                    Image(systemName: "checkmark")
                                        .font(.caption2.bold())
                                        .foregroundStyle(.white)
                                }
                        } else if stage == order.stage {
                            Circle()
                                .strokeBorder(AppTheme.primary, lineWidth: 2)
                                .background(Circle().fill(AppTheme.surface))
                                .frame(width: 32, height: 32)
                                .overlay {
                                    Image(systemName: "wrench.and.screwdriver")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.primary)
                                }
                        } else {
                            Circle()
                                .fill(Color(uiColor: .tertiarySystemFill))
                                .frame(width: 24, height: 24)
                                .overlay {
                                    Circle()
                                        .fill(AppTheme.secondaryLabel)
                                        .frame(width: 6, height: 6)
                                }
                        }
                    }
                    .frame(height: 32)

                    Text(stage.title)
                        .font(stage == order.stage ? .caption.weight(.semibold) : .caption2)
                        .foregroundStyle(stage.rawValue <= order.stage.rawValue ? AppTheme.primary : AppTheme.secondaryLabel)
                }
                .frame(maxWidth: .infinity)

                if stage != Order.Stage.allCases.last {
                    // connector drawn via background line below
                }
            }
        }
        .background(alignment: .top) {
            Capsule()
                .fill(AppTheme.outlineVariant)
                .frame(height: 2)
                .padding(.horizontal, 40)
                .padding(.top, 15)
        }
        .padding(.vertical, 8)
    }

    private var demandSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                Text(order.demand.title)
                    .font(.title3.weight(.semibold))
                HStack(spacing: 8) {
                    ForEach(order.demand.tags, id: \.self) { tag in
                        Text(tag)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(uiColor: .tertiarySystemFill))
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                }
            }
            .padding(16)

            Divider().padding(.leading, 16)

            DisclosureGroup("需求详情与验收标准") {
                Text("""
                1. 电脑无法开机，按电源键无反应。
                2. 需上门检测硬件故障并修复。
                3. 验收标准：\(order.demand.expectedOutcome)
                """)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)
                .padding(.top, 8)
            }
            .padding(16)
            .tint(AppTheme.onSurface)
        }
        .jiumuCard()
    }

    private var providerSection: some View {
        HStack {
            Circle()
                .fill(AppTheme.primary.opacity(0.15))
                .frame(width: 48, height: 48)
                .overlay {
                    Text(String(order.provider.name.prefix(1)))
                        .font(.headline)
                        .foregroundStyle(AppTheme.primary)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(order.provider.name)
                    .font(.headline)
                Text("已完成 \(order.provider.completedOrders) 单 · 好评率 \(Int(order.provider.goodRate * 100))%")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryLabel)
            }

            Spacer()

            Button {} label: {
                Image(systemName: "bubble.left.fill")
                    .foregroundStyle(AppTheme.primary)
                    .frame(width: 40, height: 40)
                    .background(Color(uiColor: .tertiarySystemFill))
                    .clipShape(Circle())
            }
        }
        .padding(16)
        .jiumuCard()
    }

    private var fulfillmentSection: some View {
        VStack(spacing: 0) {
            infoRow("服务状态", order.submittedAtText, valueColor: AppTheme.primary)
            Divider().padding(.leading, 16)
            infoRow("验收期限", order.demand.deadlineText, valueColor: AppTheme.error)
        }
        .jiumuCard()
    }

    private var acceptanceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("验收操作")
                .font(.headline)

            Button {
                Task { await confirmOrder() }
            } label: {
                Group {
                    if isActing {
                        ProgressView().tint(.white)
                    } else {
                        Label("确认完成并付款", systemImage: "checkmark.seal.fill")
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(AppTheme.primary)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.buttonRadius, style: .continuous))
            }
            .disabled(isActing)

            Button {
                showRejectSheet = true
            } label: {
                Text("拒绝并提交证据")
                    .font(.headline)
                    .foregroundStyle(AppTheme.error)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .overlay {
                        RoundedRectangle(cornerRadius: AppTheme.buttonRadius, style: .continuous)
                            .strokeBorder(AppTheme.error, lineWidth: 1)
                    }
            }
            .disabled(isActing)

            Text("请根据发布时填写的期望效果进行验收")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryLabel)
                .frame(maxWidth: .infinity)
        }
        .padding(16)
        .jiumuCard()
    }

    private func confirmOrder() async {
        isActing = true
        defer { isActing = false }
        do {
            try await session.orderService.confirm(id: order.id)
            order.stage = .completed
            actionMessage = "已确认完成并结算"
        } catch {
            actionMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    private var settlementSection: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation { showSettlement.toggle() }
            } label: {
                HStack {
                    Label("结算明细", systemImage: "doc.text")
                        .font(.headline)
                        .foregroundStyle(AppTheme.onSurface)
                    Spacer()
                    Text(order.totalDue.currencyText)
                        .font(.headline)
                        .foregroundStyle(AppTheme.primary)
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(showSettlement ? 90 : 0))
                        .foregroundStyle(AppTheme.secondaryLabel)
                }
                .padding(16)
            }

            if showSettlement {
                Divider()
                settleRow("预期金额", order.dealAmount.currencyText)
                Divider().padding(.leading, 16)
                settleRow("已托管", order.escrowAmount.currencyText)
                Divider().padding(.leading, 16)
                settleRow("待支付", order.remainingPay.currencyText)
                Divider().padding(.leading, 16)
                settleRow("服务费", order.serviceFee.currencyText)
                Divider()
                HStack {
                    Text("总计待支付")
                        .font(.headline)
                    Spacer()
                    Text(order.totalDue.currencyText)
                        .font(.title2.bold())
                        .foregroundStyle(AppTheme.primary)
                }
                .padding(16)
                .background(AppTheme.groupedBackground.opacity(0.5))
            }
        }
        .jiumuCard()
    }

    private func infoRow(_ title: String, _ value: String, valueColor: Color) -> some View {
        HStack {
            Text(title)
                .font(.body)
            Spacer()
            Text(value)
                .font(.subheadline)
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
        }
        .padding(16)
    }

    private func settleRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)
            Spacer()
            Text(value)
                .font(.subheadline)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

private struct RejectEvidenceSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSession.self) private var session
    let orderId: String
    var onDone: (String) -> Void
    @State private var reason = ""
    @State private var isSubmitting = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("说明未达到的期望效果", text: $reason, axis: .vertical)
                        .lineLimit(3...6)
                } footer: {
                    Text("拒绝付款需要提供证据，平台将据此调解。图片上传下一阶段接入。")
                }
            }
            .navigationTitle("拒绝付款")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("提交争议", role: .destructive) {
                        Task { await submit() }
                    }
                    .disabled(reason.isEmpty || isSubmitting)
                }
            }
        }
    }

    private func submit() async {
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            try await session.orderService.dispute(id: orderId)
            onDone(reason)
            dismiss()
        } catch {
            onDone((error as? LocalizedError)?.errorDescription ?? error.localizedDescription)
            dismiss()
        }
    }
}

#Preview {
    NavigationStack {
        OrderDetailView(order: MockData.sampleOrder)
    }
}
