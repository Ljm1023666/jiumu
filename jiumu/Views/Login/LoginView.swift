import SwiftUI

struct LoginView: View {
    @Bindable var session: AppSession
    @State private var phone = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var isLoading = false
    @State private var errorMessage: String?

    private var canSubmit: Bool {
        phone.count >= 11 && password.count >= 1 && !isLoading
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 24)

            branding

            backendStatusBanner
                .padding(.bottom, 12)

            formSection
                .padding(.top, 8)

            Button {
                Task { await submit() }
            } label: {
                Group {
                    if isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text("登录")
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(canSubmit ? AppTheme.primary : AppTheme.primary.opacity(0.4))
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.buttonRadius, style: .continuous))
            }
            .disabled(!canSubmit)
            .padding(.top, 16)

            Text("与 Ninewood Web 共用账号 · 平台担保交易")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryLabel)
                .padding(.top, 16)

            Spacer()

            Text("登录即表示你已阅读并同意《用户协议》和《隐私政策》")
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryLabel)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, AppTheme.horizontalPadding)
        .padding(.bottom, 24)
        .background(AppTheme.groupedBackground.ignoresSafeArea())
        .alert("登录失败", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var backendStatusBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Circle()
                    .fill(session.backendReachable ? AppTheme.openStatus : AppTheme.error)
                    .frame(width: 8, height: 8)
                Text(session.backendStatusMessage)
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                if !session.backendReachable {
                    Button("重试") {
                        Task { await session.checkBackend() }
                    }
                    .font(.caption)
                }
            }

            if !session.backendReachable {
                Text("九木必须连接统一云端后端才能使用。请检查网络后重试；若持续失败，由服务端运维修复域名、TLS 或 API 进程。")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.secondaryLabel)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(AppTheme.surface.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var branding: some View {
        VStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(AppTheme.surface)
                .frame(width: 96, height: 96)
                .overlay {
                    Image(systemName: "tree.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(AppTheme.primary)
                }
                .shadow(color: .black.opacity(0.06), radius: 8, y: 2)

            Text("九木")
                .font(.largeTitle.bold())
                .foregroundStyle(AppTheme.onSurface)

            Text("Ninewood")
                .font(.title3)
                .foregroundStyle(AppTheme.secondaryLabel)

            Text("让每一个需求，都找到可靠的回应")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)
                .multilineTextAlignment(.center)
        }
        .padding(.bottom, 24)
    }

    private var formSection: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text("+86")
                    .font(.body)
                    .frame(width: 44, alignment: .leading)
                TextField("请输入手机号", text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)

            Divider().padding(.leading, 16)

            HStack {
                Group {
                    if showPassword {
                        TextField("请输入密码", text: $password)
                    } else {
                        SecureField("请输入密码", text: $password)
                    }
                }
                .textContentType(.password)

                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                        .foregroundStyle(AppTheme.secondaryLabel)
                }
                .accessibilityLabel(showPassword ? "隐藏密码" : "显示密码")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .jiumuCard()
    }

    private func submit() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await session.login(phone: phone, password: password)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

#Preview {
    LoginView(session: AppSession())
}
