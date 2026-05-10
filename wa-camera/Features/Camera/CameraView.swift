//
//  CameraView.swift
//  和カメラ - メインのカメラ画面
//

import SwiftUI

struct CameraView: View {
    @State private var camera = CameraService()
    @State private var permissions = PermissionManager()
    @State private var capturedImage: CapturedPayload?
    @State private var selectedPresetID: String = PresetCatalog.defaultPreset.id
    @State private var showsPermissionGate = false
    @State private var showsAlbum = false
    @State private var showsPaywall = false
    @State private var showsSettings = false
    @State private var showsOnboarding = !UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
    @State private var subscription = SubscriptionState.shared
    @State private var purchase = PurchaseManager()

    var body: some View {
        ZStack {
            WaTextureBackground(tone: .sumi)

            if permissions.cameraStatus == .authorized {
                cameraStack
            } else {
                permissionGate
            }
        }
        .statusBarHidden(true)
        .preferredColorScheme(.dark)
        .task {
            await bootstrap()
        }
        .onChange(of: showsOnboarding) { _, presented in
            // オンボーディング閉じた直後にカメラ初期化を再試行する
            if !presented {
                Task { await bootstrap() }
            }
        }
        .fullScreenCover(item: capturedBinding) { wrapper in
            EditView(image: wrapper.image, presetID: wrapper.presetID) {
                capturedImage = nil
            }
        }
        .fullScreenCover(isPresented: $showsAlbum) {
            AlbumView()
        }
        .sheet(isPresented: $showsPaywall) {
            PaywallView()
        }
        .sheet(isPresented: $showsSettings) {
            SettingsView()
        }
        .fullScreenCover(isPresented: $showsOnboarding) {
            OnboardingView(isPresented: $showsOnboarding)
        }
        .task {
            await purchase.refreshSubscriptionState()
        }
    }

    // MARK: - Bootstrap

    private func bootstrap() async {
        // オンボーディング表示中はカメラ権限要求しない（v1.1 修正）
        if showsOnboarding { return }
        permissions.refresh()
        if permissions.cameraStatus == .unknown {
            _ = await permissions.requestCamera()
        }
        if permissions.cameraStatus == .authorized {
            await camera.configureAndStart()
        } else {
            showsPermissionGate = true
        }
    }

    // MARK: - Camera Stack

    private var cameraStack: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, WaSpacing.m)
                .padding(.top, WaSpacing.xs)

            previewArea
                .padding(.horizontal, WaSpacing.s)
                .padding(.top, WaSpacing.s)

            presetStrip
                .padding(.top, WaSpacing.m)

            bottomBar
                .padding(.horizontal, WaSpacing.l)
                .padding(.top, WaSpacing.m)
                .padding(.bottom, WaSpacing.l)
        }
    }

    private var topBar: some View {
        HStack(spacing: WaSpacing.xs) {
            Button {
                cycleFlash()
            } label: {
                Image(systemName: camera.flashMode.symbolName)
            }
            .buttonStyle(WaCircleIconButtonStyle())

            Button {
                showsSettings = true
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(WaCircleIconButtonStyle())

            Spacer()

            CameraTitleView()

            Spacer()

            if !subscription.isPro {
                Button {
                    showsPaywall = true
                } label: {
                    Image(systemName: "crown.fill")
                        .foregroundStyle(WaColor.kincha)
                }
                .buttonStyle(WaCircleIconButtonStyle())
            }

            Button {
                WaHaptics.selection()
                camera.switchCamera()
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath.camera")
            }
            .buttonStyle(WaCircleIconButtonStyle())
        }
    }

    private var previewArea: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let height = side * 4.0 / 3.0
            ZStack {
                if camera.isReady {
                    MetalCameraPreviewView(publisher: camera.framePublisher)
                        .frame(width: proxy.size.width, height: min(height, proxy.size.height))
                        .clipShape(RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous)
                                .stroke(WaColor.washi.opacity(0.12), lineWidth: 0.5)
                        )
                        .overlay(
                            Group {
                                if camera.isGridVisible {
                                    GridOverlay()
                                        .clipShape(RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous))
                                }
                            }
                        )
                } else {
                    RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous)
                        .fill(WaColor.shikkoku)
                        .overlay(
                            ProgressView().tint(WaColor.washi.opacity(0.6))
                        )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(3.0/4.0, contentMode: .fit)
    }

    private var presetStrip: some View {
        PresetPickerView(
            presets: PresetCatalog.all,
            selectedID: $selectedPresetID,
            isPro: subscription.isPro,
            onSelect: { preset in
                let locked = preset.isPro && !subscription.isPro
                if locked {
                    selectedPresetID = PresetCatalog.defaultPreset.id
                    showsPaywall = true
                    return
                }
                updateFilterInput()
            }
        )
        .frame(height: 80)
        .onAppear { updateFilterInput() }
        .onChange(of: selectedPresetID) { _, _ in updateFilterInput() }
    }

    private func updateFilterInput() {
        let preset = PresetCatalog.preset(for: selectedPresetID) ?? PresetCatalog.defaultPreset
        camera.framePublisher.setFilterInput(FilterInput(preset: preset))
    }

    private var bottomBar: some View {
        HStack {
            // 左: アルバム
            Button {
                WaHaptics.soft()
                showsAlbum = true
            } label: {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 22))
                    .foregroundStyle(WaColor.washi.opacity(0.85))
                    .frame(width: 56, height: 56)
            }

            Spacer()

            // 中央: シャッター
            shutterButton

            Spacer()

            // 右: グリッド表示切り替え
            Button {
                WaHaptics.selection()
                camera.isGridVisible.toggle()
            } label: {
                Image(systemName: camera.isGridVisible ? "grid" : "square.grid.3x3")
                    .font(.system(size: 22))
                    .foregroundStyle(WaColor.washi.opacity(camera.isGridVisible ? 1.0 : 0.5))
                    .frame(width: 56, height: 56)
            }
        }
    }

    private var shutterButton: some View {
        Button {
            Task { await capture() }
        } label: {
            ZStack {
                Circle()
                    .stroke(WaColor.shu, lineWidth: 4)
                    .frame(width: 80, height: 80)

                Circle()
                    .fill(WaColor.washi)
                    .frame(width: 64, height: 64)
                    .opacity(camera.isCapturing ? 0.4 : 1.0)
                    .scaleEffect(camera.isCapturing ? 0.85 : 1.0)
                    .animation(.easeOut(duration: 0.12), value: camera.isCapturing)
            }
        }
        .buttonStyle(.plain)
        .disabled(!camera.isReady || camera.isCapturing)
    }

    private func cycleFlash() {
        WaHaptics.selection()
        let modes = CameraService.FlashMode.allCases
        if let idx = modes.firstIndex(of: camera.flashMode) {
            camera.flashMode = modes[(idx + 1) % modes.count]
        }
    }

    // MARK: - Capture flow

    private func capture() async {
        guard camera.isReady, !camera.isCapturing else { return }
        WaHaptics.shutter()
        let preset = PresetCatalog.preset(for: selectedPresetID) ?? PresetCatalog.defaultPreset
        do {
            let raw = try await camera.capturePhoto()
            // 生画像をそのまま渡し、プレセット適用は EditView 側で行う
            capturedImage = CapturedPayload(image: raw, presetID: preset.id)
        } catch {
            WaHaptics.warning()
            print("capture error: \(error)")
        }
    }

    private var capturedBinding: Binding<CapturedPayload?> {
        Binding(get: { capturedImage }, set: { capturedImage = $0 })
    }

    // MARK: - Permission Gate

    private var permissionGate: some View {
        VStack(spacing: WaSpacing.l) {
            Spacer()
            Image(systemName: "camera.aperture")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(WaColor.shu)
            Text("カメラへのアクセス")
                .font(WaTypography.title(22))
                .foregroundStyle(WaColor.washi)
            Text("和カメラで写真を撮影するために、\nカメラへのアクセスを許可してください。")
                .font(WaTypography.body(14))
                .multilineTextAlignment(.center)
                .foregroundStyle(WaColor.kinari.opacity(0.85))
                .padding(.horizontal, WaSpacing.xl)

            Button("設定を開く") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(WaPrimaryButtonStyle())
            .padding(.top, WaSpacing.m)

            Spacer()
        }
        .padding(.horizontal, WaSpacing.l)
    }
}

/// fullScreenCover の Binding 用ラッパー
struct CapturedPayload: Identifiable {
    let id = UUID()
    let image: UIImage
    let presetID: String
}

#Preview {
    CameraView()
}
